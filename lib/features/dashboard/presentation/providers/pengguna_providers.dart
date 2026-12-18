// lib/features/dashboard/presentation/providers/pengguna_providers.dart

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/network/supabase_service.dart';
import '../../../auth/domain/entities/app_role.dart';
import '../../../auth/domain/entities/profil.dart';

class PenggunaGagal implements Exception {
  const PenggunaGagal(this.pesan);
  final String pesan;
  @override
  String toString() => pesan;
}

class PenggunaRepository {
  PenggunaRepository(this._c);

  final SupabaseClient _c;

  /// Seluruh akun internal (admin utama, bupati, admin OPD, pegawai).
  Future<List<Profil>> internal() async {
    final rows = await _c
        .from('profiles')
        .select(Profil.kolomSelect)
        .inFilter('role', const [
          'admin_utama',
          'bupati',
          'admin_opd',
          'pegawai_opd',
        ])
        .order('role')
        .order('nama_lengkap');
    return rows.map<Profil>(Profil.fromMap).toList();
  }

  /// Akun masyarakat, dengan pencarian nama atau NIK.
  Future<List<Profil>> masyarakat({
    String cari = '',
    bool hanyaBelumVerifikasi = false,
    int batas = 100,
  }) async {
    var q = _c.from('profiles').select(Profil.kolomSelect).eq('role', 'masyarakat');

    if (cari.trim().isNotEmpty) {
      final k = cari.trim();
      q = q.or('nama_lengkap.ilike.%$k%,nik.ilike.%$k%');
    }
    if (hanyaBelumVerifikasi) {
      q = q.eq('is_verified', false);
    }

    final rows = await q.order('created_at', ascending: false).limit(batas);
    return rows.map<Profil>(Profil.fromMap).toList();
  }

  // ---------- TINDAKAN (semua lewat RPC ber-SECURITY DEFINER) ----------

  Future<String> buatAdminOpd({
    required String email,
    required String password,
    required String nama,
    required String opdId,
    String? nip,
    String? jabatan,
    String? noHp,
  }) async {
    final id = await _c.rpc('buat_akun_admin_opd', params: {
      'p_email': email.trim(),
      'p_password': password,
      'p_nama': nama.trim(),
      'p_opd_id': opdId,
      'p_nip': _kosongJadiNull(nip),
      'p_jabatan': _kosongJadiNull(jabatan),
      'p_no_hp': _kosongJadiNull(noHp),
    });
    return '$id';
  }

  Future<String> buatPetugas({
    required String email,
    required String password,
    required String nama,
    required String opdId,
    String? nip,
    String? jabatan,
    String? noHp,
  }) async {
    final id = await _c.rpc('buat_akun_petugas', params: {
      'p_email': email.trim(),
      'p_password': password,
      'p_nama': nama.trim(),
      'p_opd_id': opdId,
      'p_nip': _kosongJadiNull(nip),
      'p_jabatan': _kosongJadiNull(jabatan),
      'p_no_hp': _kosongJadiNull(noHp),
    });
    return '$id';
  }

  Future<String> buatAdminUtama({
    required String email,
    required String password,
    required String nama,
    String role = 'admin_utama',
    String? jabatan,
    String? noHp,
  }) async {
    final id = await _c.rpc('buat_akun_admin_utama', params: {
      'p_email': email.trim(),
      'p_password': password,
      'p_nama': nama.trim(),
      'p_role': role,
      'p_jabatan': _kosongJadiNull(jabatan),
      'p_no_hp': _kosongJadiNull(noHp),
    });
    return '$id';
  }

  Future<void> ubahPassword(String userId, String password) =>
      _c.rpc('ubah_password_pengguna', params: {
        'p_user_id': userId,
        'p_password': password,
      });

  Future<void> setStatus(String userId, bool aktif) =>
      _c.rpc('set_status_pengguna', params: {
        'p_user_id': userId,
        'p_aktif': aktif,
      });

  /// Verifikasi data masyarakat / pegawai oleh admin.
  Future<void> setVerifikasi(String userId, bool terverifikasi) => _c
      .from('profiles')
      .update({'is_verified': terverifikasi})
      .eq('id', userId);

  // ---------- PERMOHONAN PENDAFTARAN MANDIRI PEGAWAI (lihat migrasi 26/27) ----------

  /// Akun yang mendaftar sendiri lewat "Daftar Pegawai OPD" (Google),
  /// menunggu disetujui/ditolak admin utama.
  Future<List<Profil>> permohonanPegawai() async {
    final rows = await _c
        .from('profiles')
        .select(Profil.kolomSelect)
        .eq('status_pegawai', 'menunggu')
        .order('created_at', ascending: false);
    return rows.map<Profil>(Profil.fromMap).toList();
  }

  Future<void> setujuiPegawai({
    required String userId,
    required String opdId,
    String? jabatan,
  }) =>
      _c.rpc('setujui_pegawai', params: {
        'p_user_id': userId,
        'p_opd_id': opdId,
        'p_jabatan': _kosongJadiNull(jabatan),
      });

  Future<void> tolakPegawai(String userId) =>
      _c.rpc('tolak_pegawai', params: {'p_user_id': userId});

  static String? _kosongJadiNull(String? v) =>
      (v == null || v.trim().isEmpty) ? null : v.trim();
}

final penggunaRepositoryProvider = Provider<PenggunaRepository>(
  (ref) => PenggunaRepository(ref.watch(supabaseProvider)),
);

// ============================================================
// DATA
// ============================================================
final penggunaInternalProvider = FutureProvider<List<Profil>>(
  (ref) => ref.watch(penggunaRepositoryProvider).internal(),
);

/// Kata kunci pencarian akun masyarakat.
final cariMasyarakatProvider = StateProvider<String>((ref) => '');
final hanyaBelumVerifikasiWargaProvider = StateProvider<bool>((ref) => false);

final penggunaMasyarakatProvider = FutureProvider<List<Profil>>((ref) {
  return ref.watch(penggunaRepositoryProvider).masyarakat(
        cari: ref.watch(cariMasyarakatProvider),
        hanyaBelumVerifikasi: ref.watch(hanyaBelumVerifikasiWargaProvider),
      );
});

/// Permohonan pendaftaran mandiri pegawai OPD, menunggu disetujui/ditolak.
final permohonanPegawaiProvider = FutureProvider<List<Profil>>(
  (ref) => ref.watch(penggunaRepositoryProvider).permohonanPegawai(),
);

/// Filter daftar akun internal.
final filterRolePenggunaProvider = StateProvider<AppRole?>((ref) => null);
final filterOpdPenggunaProvider = StateProvider<String?>((ref) => null);

final penggunaInternalTersaringProvider = Provider<List<Profil>>((ref) {
  final semua = ref.watch(penggunaInternalProvider).valueOrNull ?? const [];
  final role = ref.watch(filterRolePenggunaProvider);
  final opd = ref.watch(filterOpdPenggunaProvider);

  return semua.where((p) {
    if (role != null && p.role != role) return false;
    if (opd != null && p.opdId != opd) return false;
    return true;
  }).toList();
});

// ============================================================
// AKSI
// ============================================================
final aksiPenggunaProvider =
    AsyncNotifierProvider.autoDispose<AksiPengguna, void>(AksiPengguna.new);

class AksiPengguna extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> _jalankan(Future<void> Function() aksi) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(aksi);
    if (!state.hasError) {
      ref.invalidate(penggunaInternalProvider);
      ref.invalidate(penggunaMasyarakatProvider);
      ref.invalidate(permohonanPegawaiProvider);
    }
    return !state.hasError;
  }

  Future<bool> buatAkun({
    required AppRole role,
    required String email,
    required String password,
    required String nama,
    String? opdId,
    String? nip,
    String? jabatan,
    String? noHp,
  }) {
    final repo = ref.read(penggunaRepositoryProvider);
    return _jalankan(() async {
      switch (role) {
        case AppRole.adminOpd:
          if (opdId == null) throw const PenggunaGagal('OPD wajib dipilih.');
          await repo.buatAdminOpd(
            email: email,
            password: password,
            nama: nama,
            opdId: opdId,
            nip: nip,
            jabatan: jabatan,
            noHp: noHp,
          );
        case AppRole.pegawaiOpd:
          if (opdId == null) throw const PenggunaGagal('OPD wajib dipilih.');
          await repo.buatPetugas(
            email: email,
            password: password,
            nama: nama,
            opdId: opdId,
            nip: nip,
            jabatan: jabatan,
            noHp: noHp,
          );
        case AppRole.adminUtama:
        case AppRole.bupati:
          await repo.buatAdminUtama(
            email: email,
            password: password,
            nama: nama,
            role: role.db,
            jabatan: jabatan,
            noHp: noHp,
          );
        case AppRole.masyarakat:
          throw const PenggunaGagal(
            'Akun masyarakat dibuat sendiri lewat aplikasi Android.',
          );
      }
    });
  }

  Future<bool> ubahPassword(String userId, String password) => _jalankan(
        () => ref
            .read(penggunaRepositoryProvider)
            .ubahPassword(userId, password),
      );

  Future<bool> setStatus(String userId, bool aktif) => _jalankan(
        () => ref.read(penggunaRepositoryProvider).setStatus(userId, aktif),
      );

  Future<bool> setVerifikasi(String userId, bool nilai) => _jalankan(
        () =>
            ref.read(penggunaRepositoryProvider).setVerifikasi(userId, nilai),
      );

  Future<bool> setujuiPegawai({
    required String userId,
    required String opdId,
    String? jabatan,
  }) =>
      _jalankan(() => ref.read(penggunaRepositoryProvider).setujuiPegawai(
            userId: userId,
            opdId: opdId,
            jabatan: jabatan,
          ));

  Future<bool> tolakPegawai(String userId) => _jalankan(
        () => ref.read(penggunaRepositoryProvider).tolakPegawai(userId),
      );
}

/// Rapikan pesan error dari PostgREST/RPC agar terbaca admin.
String pesanPenggunaError(Object error) {
  if (error is PenggunaGagal) return error.pesan;
  if (error is PostgrestException) {
    final m = error.message;
    // pesan RAISE EXCEPTION dari fungsi SQL sudah berbahasa Indonesia
    return m.replaceFirst(RegExp(r'^.*?:\s*'), '');
  }
  final teks = error.toString();
  return teks.startsWith('Exception: ') ? teks.substring(11) : teks;
}
