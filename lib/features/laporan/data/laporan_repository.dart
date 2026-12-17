// lib/features/laporan/data/laporan_repository.dart

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/foto_service.dart';
import '../../../core/services/lokasi_service.dart';
import 'laporan_models.dart';

class LaporanGagal implements Exception {
  const LaporanGagal(this.pesan);
  final String pesan;
  @override
  String toString() => pesan;
}

class HasilKirimLaporan {
  const HasilKirimLaporan({required this.id, this.nomorTiket});
  final String id;
  final String? nomorTiket;
}

class LaporanRepository {
  LaporanRepository(this._client);

  final SupabaseClient _client;
  static const _uuid = Uuid();

  String get _uid {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const LaporanGagal('Sesi berakhir, silakan masuk lagi.');
    return id;
  }

  // ------------------------------------------------------------
  // KIRIM ADUAN
  // ------------------------------------------------------------
  /// Satu pintu: warga hanya memilih kategori. Penentuan SKPD dilakukan
  /// Dinas Kominfo melalui disposisi pada dasbor.
  Future<HasilKirimLaporan> kirimAduan({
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
    if (foto.isEmpty) {
      throw const LaporanGagal('Laporan wajib menyertakan minimal satu foto.');
    }

    final uid = _uid;

    // 1. Simpan baris laporan (nomor tiket & batas SLA diisi trigger).
    final baris = await _client
        .from('laporan')
        .insert({
          'pelapor_id': uid,
          'kategori_id': kategoriId,
          'judul': judul.trim(),
          'deskripsi': deskripsi.trim(),
          'latitude': lokasi.latitude,
          'longitude': lokasi.longitude,
          'akurasi_meter': ?lokasi.akurasiMeter,
          'alamat_lokasi': (alamatKejadian?.trim().isNotEmpty ?? false)
              ? alamatKejadian!.trim()
              : lokasi.alamat,
          'desa_id': ?desaId,
          'kecamatan_id': ?kecamatanId,
          'is_anonim': anonim,
        })
        .select('id, nomor_tiket')
        .single();

    final laporanId = baris['id'] as String;

    // 2. Unggah foto ke bucket `laporan` → <uid>/<laporanId>/<uuid>.jpg
    final barisFoto = <Map<String, dynamic>>[];
    for (var i = 0; i < foto.length; i++) {
      final f = foto[i];
      final path =
          '$uid/$laporanId/${_uuid.v4()}.${FotoService.ekstensi(f.tipeKonten)}';
      await _client.storage.from(AppConstants.bucketLaporan).uploadBinary(
            path,
            f.bytes,
            fileOptions: FileOptions(contentType: f.tipeKonten, upsert: false),
          );
      final url =
          _client.storage.from(AppConstants.bucketLaporan).getPublicUrl(path);
      barisFoto.add({
        'laporan_id': laporanId,
        'storage_path': path,
        'url': url,
        'urutan': i,
      });
    }
    await _client.from('laporan_foto').insert(barisFoto);

    return HasilKirimLaporan(
      id: laporanId,
      nomorTiket: baris['nomor_tiket'] as String?,
    );
  }

  // ------------------------------------------------------------
  // BACA
  // ------------------------------------------------------------

  /// Aliran realtime laporan milik warga yang sedang login.
  Stream<List<Laporan>> streamLaporanSaya() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return Stream.value(const <Laporan>[]);
    return _client
        .from('laporan')
        .stream(primaryKey: ['id'])
        .eq('pelapor_id', uid)
        .order('created_at', ascending: false)
        .map((rows) => rows.map(Laporan.fromMap).toList());
  }

  Future<List<FotoLaporan>> fotoLaporan(String laporanId) async {
    final rows = await _client
        .from('laporan_foto')
        .select('id, url, urutan')
        .eq('laporan_id', laporanId)
        .order('urutan');
    return rows.map<FotoLaporan>(FotoLaporan.fromMap).toList();
  }

  /// Foto pertama tiap laporan — untuk thumbnail pada daftar aduan.
  Future<Map<String, String>> fotoUtama(List<String> laporanIds) async {
    if (laporanIds.isEmpty) return {};
    final rows = await _client
        .from('laporan_foto')
        .select('laporan_id, url, urutan')
        .inFilter('laporan_id', laporanIds)
        .order('urutan');
    final hasil = <String, String>{};
    for (final r in rows) {
      final id = r['laporan_id'] as String;
      hasil.putIfAbsent(id, () => '${r['url']}');
    }
    return hasil;
  }

  Future<List<RiwayatLaporan>> riwayat(String laporanId) async {
    final rows = await _client
        .from('laporan_riwayat')
        .select('id, status_lama, status_baru, catatan, created_at')
        .eq('laporan_id', laporanId)
        .order('created_at');
    return rows.map<RiwayatLaporan>(RiwayatLaporan.fromMap).toList();
  }

  /// Penyelesaian untuk sekumpulan laporan (dipakai tab Penyelesaian).
  Future<List<Penyelesaian>> penyelesaianUntuk(List<String> laporanIds) async {
    if (laporanIds.isEmpty) return const [];
    final rows = await _client
        .from('penyelesaian')
        .select(Penyelesaian.kolomSelect)
        .inFilter('laporan_id', laporanIds)
        .order('created_at', ascending: false);
    return rows.map<Penyelesaian>(Penyelesaian.fromMap).toList();
  }

  // ------------------------------------------------------------
  // UBAH
  // ------------------------------------------------------------
  Future<void> batalkan(String laporanId) async {
    await _client
        .from('laporan')
        .update({'status': 'dibatalkan'})
        .eq('id', laporanId)
        .eq('pelapor_id', _uid);
  }

  Future<void> beriRating(String laporanId, int nilai, String? catatan) async {
    await _client
        .from('laporan')
        .update({
          'rating': nilai,
          'feedback': catatan,
          'rated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', laporanId)
        .eq('pelapor_id', _uid);
  }
}
