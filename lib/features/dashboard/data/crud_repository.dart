// lib/features/dashboard/data/crud_repository.dart

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/services/foto_service.dart';

/// Repository umum untuk seluruh tabel master pada menu CRUD Data.
/// Semua penulisan dijaga RLS: hanya admin utama (dan admin OPD pada
/// jenis_laporan/informasi OPD-nya) yang diizinkan.
class CrudRepository {
  CrudRepository(this._c);

  final SupabaseClient _c;
  static const _uuid = Uuid();

  String? get _uid => _c.auth.currentUser?.id;

  // ------------------------------------------------------------
  // UMUM
  // ------------------------------------------------------------
  Future<List<Map<String, dynamic>>> daftar(
    String tabel, {
    String select = '*',
    String urut = 'created_at',
    bool naik = true,
  }) async {
    final rows =
        await _c.from(tabel).select(select).order(urut, ascending: naik);
    return rows.map<Map<String, dynamic>>((e) => e).toList();
  }

  Future<Map<String, dynamic>> simpan(
    String tabel,
    Map<String, dynamic> data, {
    String? id,
  }) async {
    final bersih = <String, dynamic>{};
    data.forEach((k, v) {
      if (v is String) {
        final t = v.trim();
        bersih[k] = t.isEmpty ? null : t;
      } else {
        bersih[k] = v;
      }
    });

    if (id == null) {
      final row = await _c.from(tabel).insert(bersih).select().single();
      return row;
    }
    final row =
        await _c.from(tabel).update(bersih).eq('id', id).select().single();
    return row;
  }

  Future<void> setAktif(String tabel, String id, bool aktif) =>
      _c.from(tabel).update({'is_active': aktif}).eq('id', id);

  Future<void> hapus(String tabel, String id) =>
      _c.from(tabel).delete().eq('id', id);

  // ------------------------------------------------------------
  // UNGGAH GAMBAR (logo, foto bupati, ikon, sampul, media ucapan)
  // ------------------------------------------------------------
  Future<String> unggahGambar({
    required String bucket,
    required FotoTerpilih foto,
    String folder = 'umum',
  }) async {
    final path =
        '$folder/${_uuid.v4()}.${FotoService.ekstensi(foto.tipeKonten)}';
    await _c.storage.from(bucket).uploadBinary(
          path,
          foto.bytes,
          fileOptions: FileOptions(contentType: foto.tipeKonten),
        );
    return _c.storage.from(bucket).getPublicUrl(path);
  }

  // ------------------------------------------------------------
  // DAERAH — satu baris identitas kabupaten
  // ------------------------------------------------------------
  Future<Map<String, dynamic>?> daerah() async {
    return _c.from('daerah').select().limit(1).maybeSingle();
  }

  Future<void> simpanDaerah(Map<String, dynamic> data, {String? id}) async {
    await simpan('daerah', data, id: id);
  }

  // ------------------------------------------------------------
  // INFORMASI
  // ------------------------------------------------------------
  Future<void> simpanInformasi(
    Map<String, dynamic> data, {
    String? id,
    required bool terbitkan,
  }) async {
    final isi = {
      ...data,
      'penulis_id': _uid,
      'is_published': terbitkan,
      if (terbitkan) 'published_at': DateTime.now().toIso8601String(),
    };
    await simpan('informasi', isi, id: id);
  }

  Future<void> setTerbitInformasi(String id, bool terbit) =>
      _c.from('informasi').update({
        'is_published': terbit,
        if (terbit) 'published_at': DateTime.now().toIso8601String(),
      }).eq('id', id);

  // ------------------------------------------------------------
  // UCAPAN BUPATI
  // ------------------------------------------------------------

  /// Simpan ucapan sebagai draf. Kirim dengan [sebarkanUcapan].
  Future<String> simpanUcapan(
    Map<String, dynamic> data, {
    String? id,
  }) async {
    final row = await simpan(
      'ucapan',
      {...data, 'created_by': _uid},
      id: id,
    );
    return row['id'] as String;
  }

  /// Sebarkan ke penerima sesuai target lalu terbitkan.
  /// Mengembalikan jumlah penerima baru.
  Future<int> sebarkanUcapan(String ucapanId) async {
    final hasil =
        await _c.rpc('fanout_ucapan', params: {'p_ucapan_id': ucapanId});
    return hasil is int ? hasil : int.tryParse('$hasil') ?? 0;
  }

  /// Perkiraan jumlah warga yang cocok dengan target — untuk pratinjau.
  Future<int> hitungTargetWarga({
    List<String> desaIds = const [],
    List<String> kecamatanIds = const [],
    List<String> pekerjaanIds = const [],
    String? gender,
    int? usiaMin,
    int? usiaMax,
  }) async {
    var q = _c
        .from('profiles')
        .select('id, tanggal_lahir')
        .eq('role', 'masyarakat')
        .eq('is_active', true);

    if (desaIds.isNotEmpty) q = q.inFilter('desa_id', desaIds);
    if (kecamatanIds.isNotEmpty) q = q.inFilter('kecamatan_id', kecamatanIds);
    if (pekerjaanIds.isNotEmpty) q = q.inFilter('pekerjaan_id', pekerjaanIds);
    if (gender != null) q = q.eq('jenis_kelamin', gender);

    final rows = await q;
    if (usiaMin == null && usiaMax == null) return rows.length;

    final kini = DateTime.now();
    var jumlah = 0;
    for (final r in rows) {
      final lahir = DateTime.tryParse('${r['tanggal_lahir']}');
      if (lahir == null) continue;
      var umur = kini.year - lahir.year;
      if (kini.month < lahir.month ||
          (kini.month == lahir.month && kini.day < lahir.day)) {
        umur--;
      }
      if (usiaMin != null && umur < usiaMin) continue;
      if (usiaMax != null && umur > usiaMax) continue;
      jumlah++;
    }
    return jumlah;
  }

  /// Cari warga untuk ucapan personal.
  Future<List<Map<String, dynamic>>> cariWarga(String kata) async {
    if (kata.trim().length < 3) return const [];
    final k = kata.trim();
    final rows = await _c
        .from('profiles')
        .select('id, nama_lengkap, nik')
        .eq('role', 'masyarakat')
        .or('nama_lengkap.ilike.%$k%,nik.ilike.%$k%')
        .limit(20);
    return rows.map<Map<String, dynamic>>((e) => e).toList();
  }
}
