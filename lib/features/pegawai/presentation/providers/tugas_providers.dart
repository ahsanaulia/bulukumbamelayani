// lib/features/pegawai/presentation/providers/tugas_providers.dart

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/supabase_service.dart';
import '../../../../core/services/foto_service.dart';
import '../../../../core/services/lokasi_service.dart';
import '../../../laporan/data/laporan_models.dart';
import '../../data/tugas_repository.dart';

final tugasRepositoryProvider = Provider<TugasRepository>(
  (ref) => TugasRepository(ref.watch(supabaseProvider)),
);

// ============================================================
// SUMBER REALTIME
// ============================================================

/// Seluruh aduan OPD (RLS yang membatasi) — dasar semua turunan di bawah.
final laporanOpdSayaProvider = StreamProvider<List<Laporan>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(tugasRepositoryProvider).streamLaporanOpd();
});

/// Baris penugasan milik pegawai yang sedang masuk.
final penugasanSayaProvider =
    StreamProvider<List<Map<String, dynamic>>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(tugasRepositoryProvider).streamPenugasanSaya();
});

/// Peta laporanId → baris penugasan saya.
final petaPenugasanProvider = Provider<Map<String, Map<String, dynamic>>>((ref) {
  final rows = ref.watch(penugasanSayaProvider).valueOrNull ?? const [];
  return {for (final r in rows) '${r['laporan_id']}': r};
});

// ============================================================
// TUGAS SAYA — persilangan dua aliran realtime di atas
// ============================================================
final tugasSayaProvider = Provider<List<Laporan>>((ref) {
  final semua = ref.watch(laporanOpdSayaProvider).valueOrNull ?? const [];
  final peta = ref.watch(petaPenugasanProvider);
  if (peta.isEmpty) return const [];
  return semua.where((l) => peta.containsKey(l.id)).toList();
});

/// True bila pegawai sudah menekan "Terima tugas" pada aduan ini.
final sudahDiterimaProvider = Provider.family<bool, String>((ref, laporanId) {
  final baris = ref.watch(petaPenugasanProvider)[laporanId];
  return baris != null && baris['diterima_at'] != null;
});

/// Tugas yang belum ditutup.
final tugasAktifProvider = Provider<List<Laporan>>((ref) {
  return ref.watch(tugasSayaProvider).where((l) => !l.tertutup).toList();
});

/// Tugas yang belum ditekan "Terima tugas" oleh pegawai.
final tugasBaruProvider = Provider<List<Laporan>>((ref) {
  final peta = ref.watch(petaPenugasanProvider);
  return ref
      .watch(tugasSayaProvider)
      .where((l) => !l.tertutup && peta[l.id]?['diterima_at'] == null)
      .toList();
});

final tugasSelesaiProvider = Provider<List<Laporan>>((ref) {
  return ref.watch(tugasSayaProvider).where((l) => l.selesai).toList();
});

final fotoUtamaTugasProvider =
    FutureProvider<Map<String, String>>((ref) async {
  final tugas = ref.watch(tugasSayaProvider);
  if (tugas.isEmpty) return {};
  return ref
      .watch(tugasRepositoryProvider)
      .fotoUtama(tugas.map((l) => l.id).toList());
});

final fotoTugasProvider =
    FutureProvider.family<List<FotoLaporan>, String>((ref, laporanId) {
  return ref.watch(tugasRepositoryProvider).fotoLaporan(laporanId);
});

final detilLaporanProvider =
    FutureProvider.family<Map<String, dynamic>?, String>((ref, laporanId) {
  ref.watch(laporanOpdSayaProvider);
  return ref.watch(tugasRepositoryProvider).keteranganLaporan(laporanId);
});

/// Identitas pelapor — kosong bila warga menyembunyikan identitasnya.
final pelaporTugasProvider =
    FutureProvider.family<Map<String, dynamic>?, String>((ref, laporanId) async {
  final l = ref.watch(tugasProvider(laporanId));
  if (l == null || l.isAnonim) return null;
  return ref.watch(tugasRepositoryProvider).pelapor(l.pelaporId);
});

final timTugasProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>(
        (ref, laporanId) async {
  ref.watch(penugasanSayaProvider);
  return ref.watch(tugasRepositoryProvider).timPetugas(laporanId);
});

final tugasProvider = Provider.family<Laporan?, String>((ref, id) {
  for (final l in ref.watch(tugasSayaProvider)) {
    if (l.id == id) return l;
  }
  return null;
});

// ============================================================
// PENYELESAIAN SAYA — REALTIME
// ============================================================
final denyutPenyelesaianProvider =
    StreamProvider<List<Map<String, dynamic>>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(tugasRepositoryProvider).streamPenyelesaian();
});

final penyelesaianPegawaiProvider =
    FutureProvider<List<Penyelesaian>>((ref) async {
  await ref.watch(denyutPenyelesaianProvider.future);
  return ref.watch(tugasRepositoryProvider).penyelesaianSaya();
});

// ============================================================
// AKSI PETUGAS
// ============================================================
final aksiTugasProvider =
    AsyncNotifierProvider.autoDispose<AksiTugas, void>(AksiTugas.new);

class AksiTugas extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  TugasRepository get _repo => ref.read(tugasRepositoryProvider);

  Future<bool> terima(String laporanId) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repo.terimaTugas(laporanId));
    return !state.hasError;
  }

  Future<bool> kirimPenyelesaian({
    required String laporanId,
    required String opdId,
    required String deskripsi,
    required TitikLokasi lokasi,
    required List<FotoTerpilih> foto,
    bool isFinal = true,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _repo.kirimPenyelesaian(
        laporanId: laporanId,
        opdId: opdId,
        deskripsi: deskripsi,
        lokasi: lokasi,
        foto: foto,
        isFinal: isFinal,
      ),
    );
    if (!state.hasError) {
      ref.invalidate(penyelesaianPegawaiProvider);
    }
    return !state.hasError;
  }
}

/// Lokasi GPS untuk form penyelesaian.
final lokasiPenyelesaianProvider = AsyncNotifierProvider.autoDispose<
    LokasiPenyelesaian, TitikLokasi?>(LokasiPenyelesaian.new);

class LokasiPenyelesaian extends AutoDisposeAsyncNotifier<TitikLokasi?> {
  @override
  Future<TitikLokasi?> build() => LokasiService.ambilPosisi();

  Future<void> ambilUlang() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(LokasiService.ambilPosisi);
  }
}

String pesanTugasError(Object error) {
  if (error is TugasGagal) return error.pesan;
  if (error is LokasiGagal) return error.pesan;
  final teks = error.toString();
  if (teks.contains('row-level security')) {
    return 'Anda tidak memiliki izin untuk tindakan ini.';
  }
  if (teks.contains('uq_penyelesaian_final')) {
    return 'Laporan ini sudah pernah ditutup dengan penyelesaian akhir.';
  }
  if (teks.contains('SocketException') || teks.contains('Failed host lookup')) {
    return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
  }
  return teks.startsWith('Exception: ') ? teks.substring(11) : teks;
}
