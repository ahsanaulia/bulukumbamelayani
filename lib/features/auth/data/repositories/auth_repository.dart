// lib/features/auth/data/repositories/auth_repository.dart

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/profil.dart';

class AuthFailure implements Exception {
  final String pesan;
  const AuthFailure(this.pesan);
  @override
  String toString() => pesan;
}

class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  User? get user => _client.auth.currentUser;
  Session? get session => _client.auth.currentSession;

  // ------------------------------------------------------------
  // PENDAFTARAN MANDIRI PEGAWAI (via Google, menunggu persetujuan admin)
  // ------------------------------------------------------------
  static const _kPenandaDaftarPegawai = 'daftar_sebagai_pegawai';

  /// Dipanggil layar "Daftar Pegawai OPD" SEBELUM memicu Google sign-in,
  /// supaya setelah redirect kembali (web) atau selesai (Android) aplikasi
  /// tahu permohonan ini harus ditandai sebagai pegawai, bukan masyarakat
  /// biasa. Disimpan di penyimpanan lokal karena alur redirect web memutus
  /// alur async biasa (halaman dimuat ulang).
  Future<void> tandaiNiatDaftarPegawai() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(_kPenandaDaftarPegawai, true);
  }

  /// Dibaca sekali oleh [ProfilNotifier] setelah sesi terbentuk. Mengembalikan
  /// true bila penanda ada -- lalu menghapusnya supaya tidak terulang.
  Future<bool> cekDanBersihkanNiatDaftarPegawai() async {
    final sp = await SharedPreferences.getInstance();
    final ada = sp.getBool(_kPenandaDaftarPegawai) ?? false;
    if (ada) await sp.remove(_kPenandaDaftarPegawai);
    return ada;
  }

  /// TIDAK mengubah role -- hanya menandai profil ini sebagai permohonan
  /// pegawai yang menunggu persetujuan admin (lihat migrasi 26).
  Future<void> ajukanSebagaiPegawai() async {
    await _client.rpc('ajukan_sebagai_pegawai');
  }

  // ------------------------------------------------------------
  // LOGIN
  // ------------------------------------------------------------

  /// Login masyarakat memakai NIK (dipetakan ke email sintetis).
  Future<void> loginNik({
    required String nik,
    required String password,
  }) =>
      _login(AppConstants.emailDariNik(nik), password);

  /// Login pegawai / admin OPD / KOMINFO memakai email dinas.
  Future<void> loginEmail({
    required String email,
    required String password,
  }) =>
      _login(email.trim(), password);

  Future<void> _login(String email, String password) async {
    try {
      final res = await _client.auth
          .signInWithPassword(email: email, password: password);
      if (res.user == null) {
        throw const AuthFailure('Login gagal, coba lagi.');
      }
      await _catatLogin(res.user!.id);
    } on AuthApiException catch (e) {
      throw AuthFailure(_terjemahkan(e));
    }
  }

  Future<void> _catatLogin(String id) async {
    try {
      await _client
          .from('profiles')
          .update({'last_login_at': DateTime.now().toIso8601String()})
          .eq('id', id);
    } catch (_) {
      // bukan kegagalan kritis
    }
  }

  // ------------------------------------------------------------
  // GOOGLE SIGN-IN
  // Dipakai untuk login maupun pendaftaran — keduanya satu aksi yang sama.
  // Bila akun baru, trigger handle_new_user() membuat baris profiles dengan
  // nik kosong; pengguna akan diarahkan router ke pelengkapan data (NIK dkk).
  // ------------------------------------------------------------

  Future<void> signInWithGoogle() async {
    // WEB: google_sign_in_web (GIS) kerap gagal mengembalikan idToken
    // (null) akibat perubahan FedCM/Google Identity Services di browser.
    // Jadi di web kita pakai alur redirect OAuth bawaan Supabase
    // (signInWithOAuth) yang lebih stabil -- tidak lewat google_sign_in
    // sama sekali. Browser akan pindah ke halaman Google lalu kembali;
    // sesi otomatis terbentuk saat app memuat ulang (PKCE, lihat main.dart).
    if (kIsWeb) {
      try {
        final ok = await _client.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: Uri.base.origin,
        );
        if (!ok) {
          throw const AuthFailure('Gagal membuka halaman masuk Google.');
        }
      } on AuthApiException catch (e) {
        throw AuthFailure(_terjemahkan(e));
      } on AuthFailure {
        rethrow;
      } catch (e, st) {
        // ignore: avoid_print
        print('signInWithGoogle(web) error: ${e.runtimeType}: $e\n$st');
        throw AuthFailure('Masuk dengan Google gagal: $e');
      }
      return;
    }

    // ANDROID/iOS: alur native google_sign_in + signInWithIdToken,
    // ini sudah terbukti jalan -- tidak diubah.
    try {
      final google = GoogleSignIn(
        serverClientId: AppConstants.googleWebClientId,
        scopes: const ['email', 'profile'],
      );
      final akun = await google.signIn();
      if (akun == null) {
        throw const AuthFailure('Masuk dengan Google dibatalkan.');
      }
      final auth = await akun.authentication;
      final idToken = auth.idToken;
      if (idToken == null) {
        throw const AuthFailure(
          'Google tidak mengembalikan token. Coba lagi.',
        );
      }
      final res = await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: auth.accessToken,
      );
      if (res.user == null) {
        throw const AuthFailure('Masuk dengan Google gagal, coba lagi.');
      }
      await _catatLogin(res.user!.id);
    } on AuthApiException catch (e) {
      throw AuthFailure(_terjemahkan(e));
    } on AuthFailure {
      rethrow;
    } catch (e, st) {
      // ignore: avoid_print
      print('signInWithGoogle error: ${e.runtimeType}: $e\n$st');
      throw AuthFailure('Masuk dengan Google gagal: $e');
    }
  }

  /// Melengkapi data warga (NIK dkk.) setelah masuk lewat Google, di mana
  /// baris profiles sudah ada (dibuat trigger) tetapi nik masih kosong.
  Future<void> lengkapiDataWarga({
    required String nik,
    String? jenisKelamin,
    DateTime? tanggalLahir,
    String? noHp,
    String? alamat,
    String? rt,
    String? rw,
    String? kecamatanId,
    String? desaId,
    String? pekerjaanId,
    String? pekerjaanLain,
  }) async {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AuthFailure('Sesi tidak ditemukan.');

    if (await nikTerdaftar(nik)) {
      throw const AuthFailure(
        'NIK ini sudah terdaftar. Hubungi admin bila ini milik Anda.',
      );
    }

    try {
      await _client.from('profiles').update({
        'nik': nik.trim(),
        'jenis_kelamin': ?jenisKelamin,
        if (tanggalLahir != null)
          'tanggal_lahir': tanggalLahir.toIso8601String().substring(0, 10),
        if (noHp != null && noHp.isNotEmpty) 'no_hp': noHp.trim(),
        if (alamat != null && alamat.isNotEmpty) 'alamat': alamat.trim(),
        if (rt != null && rt.isNotEmpty) 'rt': rt.trim(),
        if (rw != null && rw.isNotEmpty) 'rw': rw.trim(),
        'kecamatan_id': ?kecamatanId,
        'desa_id': ?desaId,
        'pekerjaan_id': ?pekerjaanId,
        if (pekerjaanLain != null && pekerjaanLain.isNotEmpty)
          'pekerjaan_lain': pekerjaanLain.trim(),
      }).eq('id', id);
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const AuthFailure('NIK ini sudah terdaftar.');
      }
      throw AuthFailure(e.message);
    }
  }

  // ------------------------------------------------------------
  // REGISTRASI MASYARAKAT
  // ------------------------------------------------------------

  /// True bila NIK sudah dipakai akun lain.
  Future<bool> nikTerdaftar(String nik) async {
    final hasil = await _client.rpc(
      'cek_nik_terdaftar',
      params: {'p_nik': nik.trim()},
    );
    return hasil == true;
  }

  Future<void> registerMasyarakat({
    required String nik,
    required String password,
    required String namaLengkap,
    String? jenisKelamin,
    DateTime? tanggalLahir,
    String? noHp,
    String? alamat,
    String? rt,
    String? rw,
    String? kecamatanId,
    String? desaId,
    String? pekerjaanId,
    String? pekerjaanLain,
  }) async {
    if (await nikTerdaftar(nik)) {
      throw const AuthFailure(
        'NIK ini sudah terdaftar. Silakan masuk atau hubungi admin.',
      );
    }

    try {
      final res = await _client.auth.signUp(
        email: AppConstants.emailDariNik(nik),
        password: password,
        data: {
          'role': 'masyarakat',
          'nik': nik.trim(),
          'nama_lengkap': namaLengkap.trim(),
          'jenis_kelamin': ?jenisKelamin,
          if (tanggalLahir != null)
            'tanggal_lahir': tanggalLahir.toIso8601String().substring(0, 10),
          if (noHp != null && noHp.isNotEmpty) 'no_hp': noHp.trim(),
          if (alamat != null && alamat.isNotEmpty) 'alamat': alamat.trim(),
          if (rt != null && rt.isNotEmpty) 'rt': rt.trim(),
          if (rw != null && rw.isNotEmpty) 'rw': rw.trim(),
          'kecamatan_id': ?kecamatanId,
          'desa_id': ?desaId,
          'pekerjaan_id': ?pekerjaanId,
          if (pekerjaanLain != null && pekerjaanLain.isNotEmpty)
            'pekerjaan_lain': pekerjaanLain.trim(),
        },
      );

      if (res.session == null) {
        throw const AuthFailure(
          'Akun dibuat, tetapi sesi belum aktif. Nonaktifkan "Confirm email" '
          'pada Supabase Auth agar login NIK langsung berjalan.',
        );
      }
    } on AuthApiException catch (e) {
      throw AuthFailure(_terjemahkan(e));
    }
  }

  // ------------------------------------------------------------
  // PROFIL
  // ------------------------------------------------------------

  Future<Profil?> ambilProfil() async {
    final id = _client.auth.currentUser?.id;
    if (id == null) return null;
    final row = await _client
        .from('profiles')
        .select(Profil.kolomSelect)
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : Profil.fromMap(row);
  }

  Future<void> simpanFcmToken(String token) async {
    final id = _client.auth.currentUser?.id;
    if (id == null) return;
    await _client.from('profiles').update({'fcm_token': token}).eq('id', id);
  }

  Future<void> logout() => _client.auth.signOut();

  Future<void> gantiPassword(String passwordBaru) =>
      _client.auth.updateUser(UserAttributes(password: passwordBaru));

  // ------------------------------------------------------------
  String _terjemahkan(AuthApiException e) {
    final pesan = e.message.toLowerCase();
    if (pesan.contains('invalid login credentials')) {
      return 'NIK/email atau kata sandi salah.';
    }
    if (pesan.contains('already registered') ||
        pesan.contains('already been registered')) {
      return 'Akun dengan NIK/email ini sudah terdaftar.';
    }
    if (pesan.contains('email not confirmed')) {
      return 'Akun belum dikonfirmasi. Hubungi admin KOMINFO.';
    }
    if (pesan.contains('password should be at least')) {
      return 'Kata sandi minimal 6 karakter.';
    }
    if (pesan.contains('rate limit') || pesan.contains('too many')) {
      return 'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.';
    }
    return e.message;
  }
}
