// lib/features/chat/data/chat_models.dart

/// Satu utas percakapan (`public.percakapan` / view `v_percakapan`).
///
/// Empat jenis:
///   warga_kominfo → warga   ↔ admin utama Dinas Kominfo
///   kominfo_opd   → Kominfo ↔ admin OPD (utas milik OPD, bukan milik orang)
///   opd_warga     → admin OPD   ↔ warga pelapor, per-laporan
///   petugas_warga → tim petugas ↔ warga pelapor, per-laporan
class Percakapan {
  const Percakapan({
    required this.id,
    required this.jenis,
    required this.belumDibacaLawan,
    required this.belumDibacaKominfo,
    required this.status,
    this.wargaId,
    this.opdId,
    this.laporanId,
    this.pesanTerakhir,
    this.pesanTerakhirAt,
    this.namaLawan,
    this.keteranganLawan,
    this.avatarLawan,
    this.hpLawan,
    this.jumlahPesan = 0,
    this.laporanJudul,
    this.laporanNomorTiket,
  });

  final String id;
  final String jenis;
  final String? wargaId;
  final String? opdId;
  final String? laporanId;
  final String? pesanTerakhir;
  final DateTime? pesanTerakhirAt;
  final int belumDibacaLawan;
  final int belumDibacaKominfo;
  final String status;

  final String? namaLawan;
  final String? keteranganLawan;
  final String? avatarLawan;
  final String? hpLawan;
  final int jumlahPesan;
  final String? laporanJudul;
  final String? laporanNomorTiket;

  bool get dariWarga => jenis == 'warga_kominfo';

  /// Utas ini terkait satu tiket aduan (opd_warga / petugas_warga).
  bool get terkaitTiket => laporanId != null;

  String get judul => namaLawan ?? switch (jenis) {
        'warga_kominfo' => 'Warga',
        'petugas_warga' => 'Petugas',
        _ => 'OPD',
      };

  String get inisial {
    final n = judul.trim();
    if (n.isEmpty) return '?';
    final bagian = n.split(RegExp(r'\s+'));
    if (bagian.length == 1) return bagian.first.substring(0, 1).toUpperCase();
    return (bagian[0].substring(0, 1) + bagian[1].substring(0, 1)).toUpperCase();
  }

  factory Percakapan.fromMap(Map<String, dynamic> m) => Percakapan(
        id: m['id'] as String,
        jenis: (m['jenis'] as String?) ?? 'warga_kominfo',
        wargaId: m['warga_id'] as String?,
        opdId: m['opd_id'] as String?,
        laporanId: m['laporan_id'] as String?,
        pesanTerakhir: m['pesan_terakhir'] as String?,
        pesanTerakhirAt: m['pesan_terakhir_at'] == null
            ? null
            : DateTime.tryParse('${m['pesan_terakhir_at']}'),
        belumDibacaLawan: (m['belum_dibaca_lawan'] as num?)?.toInt() ?? 0,
        belumDibacaKominfo: (m['belum_dibaca_kominfo'] as num?)?.toInt() ?? 0,
        status: (m['status'] as String?) ?? 'terbuka',
        namaLawan: m['nama_lawan'] as String?,
        keteranganLawan: m['keterangan_lawan'] as String?,
        avatarLawan: m['avatar_lawan'] as String?,
        hpLawan: m['hp_lawan'] as String?,
        jumlahPesan: (m['jumlah_pesan'] as num?)?.toInt() ?? 0,
        laporanJudul: m['laporan_judul'] as String?,
        laporanNomorTiket: m['laporan_nomor_tiket'] as String?,
      );
}

/// Satu gelembung pesan (`public.pesan`).
class Pesan {
  const Pesan({
    required this.id,
    required this.percakapanId,
    required this.pengirimId,
    required this.sisi,
    required this.isi,
    required this.createdAt,
  });

  final String id;
  final String percakapanId;
  final String pengirimId;

  /// 'warga' | 'kominfo' | 'opd' | 'petugas' — disimpan di basis data supaya gelembung
  /// dapat diletakkan kiri/kanan tanpa join (stream realtime tidak bisa join).
  final String sisi;
  final String isi;
  final DateTime createdAt;

  factory Pesan.fromMap(Map<String, dynamic> m) => Pesan(
        id: m['id'] as String,
        percakapanId: m['percakapan_id'] as String,
        pengirimId: m['pengirim_id'] as String,
        sisi: (m['sisi'] as String?) ?? 'warga',
        isi: (m['isi'] as String?) ?? '',
        createdAt: DateTime.tryParse('${m['created_at']}') ?? DateTime.now(),
      );
}
