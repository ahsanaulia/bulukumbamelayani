// lib/features/auth/presentation/providers/auth_providers.dart

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/supabase_service.dart';
import '../../data/repositories/auth_repository.dart';
import '../../domain/entities/app_role.dart';
import '../../domain/entities/profil.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(supabaseProvider)),
);

// ============================================================
// PROFIL PENGGUNA YANG SEDANG LOGIN
// Sumber kebenaran untuk menentukan shell aplikasi.
// ============================================================
final profilProvider =
    AsyncNotifierProvider<ProfilNotifier, Profil?>(ProfilNotifier.new);

class ProfilNotifier extends AsyncNotifier<Profil?> {
  @override
  Future<Profil?> build() async {
    // rebuild otomatis setiap kali sesi login berubah
    ref.watch(authStateProvider);
    final repo = ref.watch(authRepositoryProvider);
    if (repo.user == null) return null;
    var profil = await repo.ambilProfil();

    // Pendaftaran mandiri pegawai: bila pengguna tadi menekan "Daftar
    // dengan Google" di layar Pegawai OPD, tandai permohonannya sekarang
    // (sekali saja) -- lihat AuthRepository.tandaiNiatDaftarPegawai().
    if (profil != null &&
        profil.role == AppRole.masyarakat &&
        profil.statusPegawai == null) {
      final adaNiat = await repo.cekDanBersihkanNiatDaftarPegawai();
      if (adaNiat) {
        await repo.ajukanSebagaiPegawai();
        profil = await repo.ambilProfil();
      }
    }

    return profil;
  }

  Future<void> muatUlang() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(authRepositoryProvider).ambilProfil(),
    );
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncValue.data(null);
  }
}

/// Role aktif; null bila belum login / profil belum termuat.
final roleProvider = Provider<AppRole?>(
  (ref) => ref.watch(profilProvider).valueOrNull?.role,
);

/// OPD pengguna (pegawai & admin OPD). Null untuk masyarakat.
final opdIdProvider = Provider<String?>(
  (ref) => ref.watch(profilProvider).valueOrNull?.opdId,
);

final sudahLoginProvider = Provider<bool>(
  (ref) => ref.watch(currentUserProvider) != null,
);

// ============================================================
// AKSI LOGIN
// ============================================================
final loginControllerProvider =
    AsyncNotifierProvider.autoDispose<LoginController, void>(
  LoginController.new,
);

class LoginController extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> loginNik({required String nik, required String password}) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref
          .read(authRepositoryProvider)
          .loginNik(nik: nik, password: password),
    );
    return !state.hasError;
  }

  Future<bool> loginEmail({
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref
          .read(authRepositoryProvider)
          .loginEmail(email: email, password: password),
    );
    return !state.hasError;
  }
}

// ============================================================
// AKSI MASUK DENGAN GOOGLE
// ============================================================
final googleSignInControllerProvider =
    AsyncNotifierProvider.autoDispose<GoogleSignInController, void>(
  GoogleSignInController.new,
);

class GoogleSignInController extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> masuk() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(authRepositoryProvider).signInWithGoogle(),
    );
    return !state.hasError;
  }

  /// Dipakai layar "Daftar Pegawai OPD" -- sama seperti [masuk], hanya
  /// menandai niat daftar sebagai pegawai sebelum memicu Google sign-in
  /// (lihat AuthRepository.tandaiNiatDaftarPegawai & ProfilNotifier.build).
  Future<bool> masukSebagaiPegawai() async {
    final repo = ref.read(authRepositoryProvider);
    await repo.tandaiNiatDaftarPegawai();
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => repo.signInWithGoogle());
    return !state.hasError;
  }
}

// ============================================================
// AKSI MELENGKAPI DATA WARGA (setelah masuk dengan Google)
// ============================================================
final lengkapiDataWargaControllerProvider =
    AsyncNotifierProvider.autoDispose<LengkapiDataWargaController, void>(
  LengkapiDataWargaController.new,
);

class LengkapiDataWargaController extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> simpan({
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
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(authRepositoryProvider).lengkapiDataWarga(
            nik: nik,
            jenisKelamin: jenisKelamin,
            tanggalLahir: tanggalLahir,
            noHp: noHp,
            alamat: alamat,
            rt: rt,
            rw: rw,
            kecamatanId: kecamatanId,
            desaId: desaId,
            pekerjaanId: pekerjaanId,
            pekerjaanLain: pekerjaanLain,
          ),
    );
    if (!state.hasError) {
      await ref.read(profilProvider.notifier).muatUlang();
    }
    return !state.hasError;
  }
}

// ============================================================
// AKSI REGISTRASI MASYARAKAT
// ============================================================
final registerControllerProvider =
    AsyncNotifierProvider.autoDispose<RegisterController, void>(
  RegisterController.new,
);

class RegisterController extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> daftar({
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
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(authRepositoryProvider).registerMasyarakat(
            nik: nik,
            password: password,
            namaLengkap: namaLengkap,
            jenisKelamin: jenisKelamin,
            tanggalLahir: tanggalLahir,
            noHp: noHp,
            alamat: alamat,
            rt: rt,
            rw: rw,
            kecamatanId: kecamatanId,
            desaId: desaId,
            pekerjaanId: pekerjaanId,
            pekerjaanLain: pekerjaanLain,
          ),
    );
    return !state.hasError;
  }
}

/// Pesan error terakhir dari sebuah AsyncValue, sudah dirapikan.
String pesanError(Object error) {
  if (error is AuthFailure) return error.pesan;
  final teks = error.toString();
  return teks.startsWith('Exception: ') ? teks.substring(11) : teks;
}
