// lib/features/dashboard/presentation/providers/crud_providers.dart

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/network/supabase_service.dart';
import '../../data/crud_repository.dart';

final crudRepositoryProvider = Provider<CrudRepository>(
  (ref) => CrudRepository(ref.watch(supabaseProvider)),
);

// ============================================================
// DAFTAR TABEL MASTER
// ============================================================
final daerahRowProvider = FutureProvider<Map<String, dynamic>?>(
  (ref) => ref.watch(crudRepositoryProvider).daerah(),
);

final opdRowsProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) => ref.watch(crudRepositoryProvider).daftar('opd', urut: 'urutan'),
);

final kategoriRowsProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) =>
      ref.watch(crudRepositoryProvider).daftar('kategori_laporan', urut: 'urutan'),
);

/// ARSIP — jenis laporan lama.
final jenisLaporanRowsProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) => ref.watch(crudRepositoryProvider).daftar(
        'jenis_laporan',
        select: '*, opd:opd_id(nama, singkatan)',
        urut: 'urutan',
      ),
);

final kecamatanRowsProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) =>
      ref.watch(crudRepositoryProvider).daftar('kecamatan', urut: 'nama'),
);

final desaRowsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>(
        (ref, kecamatanId) async {
  final semua = await ref.watch(crudRepositoryProvider).daftar(
        'desa',
        select: '*, kecamatan:kecamatan_id(nama)',
        urut: 'nama',
      );
  if (kecamatanId == null) return semua;
  return semua.where((d) => d['kecamatan_id'] == kecamatanId).toList();
});

final pekerjaanRowsProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) =>
      ref.watch(crudRepositoryProvider).daftar('pekerjaan', urut: 'urutan'),
);

final informasiRowsProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) => ref.watch(crudRepositoryProvider).daftar(
        'informasi',
        select: '*, opd:opd_id(nama, singkatan)',
        urut: 'created_at',
        naik: false,
      ),
);

final ucapanRowsProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) => ref.watch(crudRepositoryProvider).daftar(
        'ucapan',
        urut: 'created_at',
        naik: false,
      ),
);

/// Segarkan seluruh daftar master setelah ada perubahan.
void segarkanMaster(Ref ref) {
  ref
    ..invalidate(daerahRowProvider)
    ..invalidate(opdRowsProvider)
    ..invalidate(kategoriRowsProvider)
    ..invalidate(jenisLaporanRowsProvider)
    ..invalidate(kecamatanRowsProvider)
    ..invalidate(desaRowsProvider)
    ..invalidate(pekerjaanRowsProvider)
    ..invalidate(informasiRowsProvider)
    ..invalidate(ucapanRowsProvider);
}

// ============================================================
// AKSI CRUD
// ============================================================
final aksiCrudProvider =
    AsyncNotifierProvider.autoDispose<AksiCrud, void>(AksiCrud.new);

class AksiCrud extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  CrudRepository get _repo => ref.read(crudRepositoryProvider);

  Future<bool> _jalankan(Future<void> Function() aksi) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(aksi);
    if (!state.hasError) segarkanMaster(ref);
    return !state.hasError;
  }

  Future<bool> simpan(
    String tabel,
    Map<String, dynamic> data, {
    String? id,
  }) =>
      _jalankan(() => _repo.simpan(tabel, data, id: id));

  Future<bool> setAktif(String tabel, String id, bool aktif) =>
      _jalankan(() => _repo.setAktif(tabel, id, aktif));

  Future<bool> hapus(String tabel, String id) =>
      _jalankan(() => _repo.hapus(tabel, id));

  Future<bool> simpanDaerah(Map<String, dynamic> data, {String? id}) =>
      _jalankan(() => _repo.simpanDaerah(data, id: id));

  Future<bool> simpanInformasi(
    Map<String, dynamic> data, {
    String? id,
    required bool terbitkan,
  }) =>
      _jalankan(
        () => _repo.simpanInformasi(data, id: id, terbitkan: terbitkan),
      );

  Future<bool> setTerbitInformasi(String id, bool terbit) =>
      _jalankan(() => _repo.setTerbitInformasi(id, terbit));

  /// Simpan ucapan lalu (opsional) sebarkan ke penerima.
  /// Mengembalikan jumlah penerima bila disebarkan.
  Future<int?> simpanUcapan(
    Map<String, dynamic> data, {
    String? id,
    bool sebarkan = false,
  }) async {
    state = const AsyncValue.loading();
    final hasil = await AsyncValue.guard<int?>(() async {
      final ucapanId = await _repo.simpanUcapan(data, id: id);
      if (!sebarkan) return null;
      return _repo.sebarkanUcapan(ucapanId);
    });
    state = hasil.hasError
        ? AsyncValue.error(hasil.error!, hasil.stackTrace!)
        : const AsyncValue.data(null);
    if (!hasil.hasError) segarkanMaster(ref);
    return hasil.valueOrNull;
  }
}

/// Pesan error yang enak dibaca admin.
String pesanCrudError(Object error) {
  if (error is PostgrestException) {
    final m = error.message;
    if (m.contains('duplicate key')) {
      return 'Data dengan kode/nama tersebut sudah ada.';
    }
    if (m.contains('violates foreign key')) {
      return 'Data ini masih dipakai oleh data lain, tidak dapat dihapus.';
    }
    if (m.contains('row-level security')) {
      return 'Anda tidak memiliki izin untuk perubahan ini.';
    }
    return m.replaceFirst(RegExp(r'^.*?:\s*'), '');
  }
  final teks = error.toString();
  return teks.startsWith('Exception: ') ? teks.substring(11) : teks;
}
