// lib/features/laporan/presentation/providers/laporan_providers.dart

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/supabase_service.dart';
import '../../../../core/services/foto_service.dart';
import '../../../../core/services/lokasi_service.dart';
import '../../../master/data/master_models.dart';
import '../../../master/presentation/providers/master_providers.dart';
import '../../data/laporan_models.dart';
import '../../data/laporan_repository.dart';

final laporanRepositoryProvider = Provider<LaporanRepository>(
  (ref) => LaporanRepository(ref.watch(supabaseProvider)),
);

// ============================================================
// DAFTAR ADUAN WARGA — REALTIME
// ============================================================
final laporanSayaProvider = StreamProvider<List<Laporan>>((ref) {
  ref.watch(authStateProvider); // muat ulang saat sesi berubah
  return ref.watch(laporanRepositoryProvider).streamLaporanSaya();
});

/// Thumbnail (foto pertama) untuk tiap laporan pada daftar.
final fotoUtamaProvider = FutureProvider<Map<String, String>>((ref) async {
  final laporan = ref.watch(laporanSayaProvider).valueOrNull ?? const [];
  if (laporan.isEmpty) return {};
  return ref
      .watch(laporanRepositoryProvider)
      .fotoUtama(laporan.map((l) => l.id).toList());
});

final fotoLaporanProvider =
    FutureProvider.family<List<FotoLaporan>, String>((ref, laporanId) {
  return ref.watch(laporanRepositoryProvider).fotoLaporan(laporanId);
});

final riwayatLaporanProvider =
    FutureProvider.family<List<RiwayatLaporan>, String>((ref, laporanId) {
  // ikut menyegar saat status laporan berubah lewat realtime
  ref.watch(laporanSayaProvider);
  return ref.watch(laporanRepositoryProvider).riwayat(laporanId);
});

/// Satu laporan dari aliran realtime (agar detail ikut terbarui otomatis).
final laporanProvider = Provider.family<Laporan?, String>((ref, id) {
  final daftar = ref.watch(laporanSayaProvider).valueOrNull ?? const [];
  for (final l in daftar) {
    if (l.id == id) return l;
  }
  return null;
});

// ============================================================
// DAFTAR PENYELESAIAN — ikut realtime lewat laporanSayaProvider
// ============================================================
final penyelesaianSayaProvider =
    FutureProvider<List<Penyelesaian>>((ref) async {
  final laporan = ref.watch(laporanSayaProvider).valueOrNull ?? const [];
  if (laporan.isEmpty) return const [];
  return ref
      .watch(laporanRepositoryProvider)
      .penyelesaianUntuk(laporan.map((l) => l.id).toList());
});

final penyelesaianLaporanProvider =
    Provider.family<List<Penyelesaian>, String>((ref, laporanId) {
  final semua = ref.watch(penyelesaianSayaProvider).valueOrNull ?? const [];
  return semua.where((p) => p.laporanId == laporanId).toList();
});

// ============================================================
// KIRIM ADUAN
// ============================================================
final kirimAduanControllerProvider =
    AsyncNotifierProvider.autoDispose<KirimAduanController, HasilKirimLaporan?>(
  KirimAduanController.new,
);

class KirimAduanController
    extends AutoDisposeAsyncNotifier<HasilKirimLaporan?> {
  @override
  FutureOr<HasilKirimLaporan?> build() => null;

  Future<HasilKirimLaporan?> kirim({
    required String kategoriId,
    required String judul,
    required String deskripsi,
    required TitikLokasi lokasi,
    required List<FotoTerpilih> foto,
    String? alamatKejadian,
    String? desaId,
    String? kecamatanId,
    bool anonim = false,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(laporanRepositoryProvider).kirimAduan(
            kategoriId: kategoriId,
            judul: judul,
            deskripsi: deskripsi,
            lokasi: lokasi,
            foto: foto,
            alamatKejadian: alamatKejadian,
            desaId: desaId,
            kecamatanId: kecamatanId,
            anonim: anonim,
          ),
    );
    return state.valueOrNull;
  }
}

// ============================================================
// LOKASI GPS UNTUK FORM
// ============================================================
final lokasiFormProvider =
    AsyncNotifierProvider.autoDispose<LokasiFormController, TitikLokasi?>(
  LokasiFormController.new,
);

class LokasiFormController extends AutoDisposeAsyncNotifier<TitikLokasi?> {
  @override
  Future<TitikLokasi?> build() async {
    // ambil posisi begitu form dibuka
    return LokasiService.ambilPosisi();
  }

  Future<void> ambilUlang() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(LokasiService.ambilPosisi);
  }
}

// ============================================================
// KATEGORI — pencarian nama dari id (aliran realtime tidak membawa join)
// ============================================================
final kategoriPetaProvider = Provider<Map<String, KategoriLaporan>>((ref) {
  final list = ref.watch(kategoriListProvider).valueOrNull ?? const [];
  return {for (final k in list) k.id: k};
});

final kategoriDariIdProvider =
    Provider.family<KategoriLaporan?, String?>((ref, id) {
  if (id == null) return null;
  return ref.watch(kategoriPetaProvider)[id];
});

/// Ubah error menjadi kalimat yang enak dibaca warga.
String pesanLaporanError(Object error) {
  if (error is LaporanGagal) return error.pesan;
  if (error is LokasiGagal) return error.pesan;
  final teks = error.toString();
  if (teks.contains('row-level security')) {
    return 'Anda tidak memiliki izin untuk tindakan ini.';
  }
  if (teks.contains('SocketException') || teks.contains('Failed host lookup')) {
    return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
  }
  return teks.startsWith('Exception: ') ? teks.substring(11) : teks;
}
