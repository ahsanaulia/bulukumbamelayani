// lib/features/pegawai/data/tugas_repository.dart

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/foto_service.dart';
import '../../../core/services/lokasi_service.dart';
import '../../laporan/data/laporan_models.dart';

class TugasGagal implements Exception {
  const TugasGagal(this.pesan);
  final String pesan;
  @override
  String toString() => pesan;
}

class TugasRepository {
  TugasRepository(this._client);

  final SupabaseClient _client;
  static const _uuid = Uuid();

  String get _uid {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const TugasGagal('Sesi berakhir, silakan masuk lagi.');
    return id;
  }

  // ------------------------------------------------------------
  // BACA — semuanya realtime
  // ------------------------------------------------------------

  /// Penugasan yang ditujukan kepada pegawai yang sedang masuk.
  ///
  /// Sejak satu aduan boleh dikerjakan TIM, penugasan tidak lagi disimpan
  /// pada kolom `laporan.petugas_id` melainkan pada tabel `laporan_petugas`.
  /// `stream()` tidak bisa join, jadi dipakai dua aliran: daftar penugasan
  /// ini dan daftar aduan OPD, lalu disilangkan di lapisan provider.
  Stream<List<Map<String, dynamic>>> streamPenugasanSaya() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return Stream.value(const <Map<String, dynamic>>[]);
    return _client
        .from('laporan_petugas')
        .stream(primaryKey: ['id'])
        .eq('petugas_id', uid)
        .order('ditugaskan_at', ascending: false);
  }

  /// Seluruh laporan yang boleh dilihat pegawai (RLS membatasi ke OPD-nya).
  Stream<List<Laporan>> streamLaporanOpd() {
    return _client
        .from('laporan')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((rows) => rows.map(Laporan.fromMap).toList());
  }

  /// Denyut realtime tabel penyelesaian (pemicu pengambilan ulang).
  Stream<List<Map<String, dynamic>>> streamPenyelesaian() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return Stream.value(const <Map<String, dynamic>>[]);
    return _client
        .from('penyelesaian')
        .stream(primaryKey: ['id'])
        .eq('petugas_id', uid)
        .order('created_at', ascending: false);
  }

  Future<List<Penyelesaian>> penyelesaianSaya() async {
    final rows = await _client
        .from('penyelesaian')
        .select(Penyelesaian.kolomSelect)
        .eq('petugas_id', _uid)
        .order('created_at', ascending: false);
    return rows.map<Penyelesaian>(Penyelesaian.fromMap).toList();
  }

  Future<List<FotoLaporan>> fotoLaporan(String laporanId) async {
    final rows = await _client
        .from('laporan_foto')
        .select('id, url, urutan')
        .eq('laporan_id', laporanId)
        .order('urutan');
    return rows.map<FotoLaporan>(FotoLaporan.fromMap).toList();
  }

  Future<Map<String, String>> fotoUtama(List<String> laporanIds) async {
    if (laporanIds.isEmpty) return {};
    final rows = await _client
        .from('laporan_foto')
        .select('laporan_id, url, urutan')
        .inFilter('laporan_id', laporanIds)
        .order('urutan');
    final hasil = <String, String>{};
    for (final r in rows) {
      hasil.putIfAbsent(r['laporan_id'] as String, () => '${r['url']}');
    }
    return hasil;
  }

  /// Keterangan tambahan sebuah aduan untuk petugas.
  ///
  /// PRIVASI: identitas pelapor TIDAK diminta di sini. Basis data yang
  /// menegakkan aturannya — petugas hanya menerima baris profil pelapor bila
  /// warga tidak mengaktifkan "Sembunyikan identitas" pada aduan tersebut.
  Future<Map<String, dynamic>?> keteranganLaporan(String laporanId) async {
    final row = await _client
        .from('laporan')
        .select('is_anonim, cara_penyelesaian, '
            'kategori:kategori_id(nama, ikon, warna), '
            'opd:opd_id(nama, singkatan)')
        .eq('id', laporanId)
        .maybeSingle();
    return row;
  }

  /// Identitas pelapor — hanya terisi bila aduan tidak disembunyikan.
  /// Bila warga menyembunyikan identitasnya, RLS mengembalikan baris kosong.
  Future<Map<String, dynamic>?> pelapor(String pelaporId) async {
    return _client
        .from('profiles')
        .select('nama_lengkap, no_hp, avatar_url')
        .eq('id', pelaporId)
        .maybeSingle();
  }

  /// Rekan satu tim pada sebuah aduan.
  Future<List<Map<String, dynamic>>> timPetugas(String laporanId) async {
    final rows = await _client
        .from('laporan_petugas')
        .select('petugas_id, peran, diterima_at, '
            'petugas:petugas_id(nama_lengkap, avatar_url)')
        .eq('laporan_id', laporanId);
    return rows.cast<Map<String, dynamic>>();
  }

  // ------------------------------------------------------------
  // TINDAKAN
  // ------------------------------------------------------------

  /// Petugas menerima tugas → mencatat waktu terima pada barisnya sendiri.
  /// Status aduan tidak diubah di sini: aduan sudah berstatus "dikerjakan"
  /// sejak admin OPD menugaskan.
  Future<void> terimaTugas(String laporanId) async {
    await _client.rpc('terima_tugas', params: {'p_laporan_id': laporanId});
  }

  /// Kirim penyelesaian: uraian + titik GPS + foto bukti.
  Future<String> kirimPenyelesaian({
    required String laporanId,
    required String opdId,
    required String deskripsi,
    required TitikLokasi lokasi,
    required List<FotoTerpilih> foto,
    bool isFinal = true,
    double? biaya,
    String jenis = 'lapangan',
  }) async {
    if (foto.isEmpty) {
      throw const TugasGagal('Penyelesaian wajib menyertakan foto bukti.');
    }

    final uid = _uid;

    final baris = await _client
        .from('penyelesaian')
        .insert({
          'laporan_id': laporanId,
          'petugas_id': uid,
          'opd_id': opdId,
          'deskripsi': deskripsi.trim(),
          'latitude': lokasi.latitude,
          'longitude': lokasi.longitude,
          'akurasi_meter': ?lokasi.akurasiMeter,
          'alamat_lokasi': ?lokasi.alamat,
          'biaya': ?biaya,
          'is_final': isFinal,
          'jenis': jenis,
        })
        .select('id')
        .single();

    final penyelesaianId = baris['id'] as String;

    final barisFoto = <Map<String, dynamic>>[];
    for (var i = 0; i < foto.length; i++) {
      final f = foto[i];
      final path =
          '$uid/$penyelesaianId/${_uuid.v4()}.${FotoService.ekstensi(f.tipeKonten)}';
      await _client.storage
          .from(AppConstants.bucketPenyelesaian)
          .uploadBinary(
            path,
            f.bytes,
            fileOptions: FileOptions(contentType: f.tipeKonten, upsert: false),
          );
      final url = _client.storage
          .from(AppConstants.bucketPenyelesaian)
          .getPublicUrl(path);
      barisFoto.add({
        'penyelesaian_id': penyelesaianId,
        'storage_path': path,
        'url': url,
        'urutan': i,
      });
    }
    await _client.from('penyelesaian_foto').insert(barisFoto);

    return penyelesaianId;
  }
}
