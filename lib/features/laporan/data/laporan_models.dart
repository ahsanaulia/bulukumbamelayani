// lib/features/laporan/data/laporan_models.dart

/// Baris `public.laporan`. Dipakai juga untuk hasil realtime `stream()`
/// sehingga tidak bergantung pada kolom hasil join.
class Laporan {
  final String id;
  final String? nomorTiket;
  final String pelaporId;
  final String? jenisLaporanId;
  final String? kategoriId;
  final String? kategoriNama;
  final String? opdId;
  final String judul;
  final String deskripsi;
  final String prioritas; // umum | penting | darurat
  final String status;

  final double latitude;
  final double longitude;
  final double? akurasiMeter;
  final String? alamatLokasi;

  final bool approvedKominfo;
  final DateTime? approvedAt;
  final String? alasanPenolakan;

  final String? petugasId;
  final DateTime? assignedAt;
  final DateTime? selesaiAt;
  final DateTime? batasSlaAt;
  final bool? isTepatWaktu;

  final int? durasiTotalMenit;
  final int? rating;
  final DateTime createdAt;

  /// Saklar "Sembunyikan identitas" yang dipilih warga.
  final bool isAnonim;

  /// Penangguhan oleh OPD — alasannya dibaca warga.
  final String? alasanPenangguhan;
  final DateTime? ditangguhkanAt;

  /// 'lapangan' (dikerjakan petugas) atau 'kantor' (diselesaikan admin OPD).
  final String? caraPenyelesaian;

  /// Kolom hasil join v_laporan_detail — hanya terisi di dasbor.
  final String? pelaporNama;
  final String? pelaporHp;
  final String? pelaporAlamat;
  final String? opdNama;
  final int jumlahPetugas;

  const Laporan({
    required this.id,
    required this.pelaporId,
    required this.judul,
    required this.deskripsi,
    required this.prioritas,
    required this.status,
    required this.latitude,
    required this.longitude,
    required this.createdAt,
    this.nomorTiket,
    this.jenisLaporanId,
    this.kategoriId,
    this.kategoriNama,
    this.opdId,
    this.akurasiMeter,
    this.alamatLokasi,
    this.approvedKominfo = false,
    this.approvedAt,
    this.alasanPenolakan,
    this.petugasId,
    this.assignedAt,
    this.selesaiAt,
    this.batasSlaAt,
    this.isTepatWaktu,
    this.durasiTotalMenit,
    this.rating,
    this.isAnonim = false,
    this.alasanPenangguhan,
    this.ditangguhkanAt,
    this.caraPenyelesaian,
    this.pelaporNama,
    this.pelaporHp,
    this.pelaporAlamat,
    this.opdNama,
    this.jumlahPetugas = 0,
  });

  static double _double(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

  static DateTime? _tanggal(dynamic v) =>
      v == null ? null : DateTime.tryParse('$v');

  factory Laporan.fromMap(Map<String, dynamic> m) => Laporan(
        id: m['id'] as String,
        nomorTiket: m['nomor_tiket'] as String?,
        pelaporId: m['pelapor_id'] as String,
        jenisLaporanId: m['jenis_laporan_id'] as String?,
        kategoriId: m['kategori_id'] as String?,
        kategoriNama: m['kategori'] is Map
            ? (m['kategori'] as Map)['nama'] as String?
            : m['kategori_nama'] as String?,
        opdId: m['opd_id'] as String?,
        judul: (m['judul'] as String?) ?? '',
        deskripsi: (m['deskripsi'] as String?) ?? '',
        prioritas: (m['prioritas'] as String?) ?? 'penting',
        status: (m['status'] as String?) ?? 'diterima',
        latitude: _double(m['latitude']),
        longitude: _double(m['longitude']),
        akurasiMeter:
            m['akurasi_meter'] == null ? null : _double(m['akurasi_meter']),
        alamatLokasi: m['alamat_lokasi'] as String?,
        approvedKominfo: (m['approved_kominfo'] as bool?) ?? false,
        approvedAt: _tanggal(m['approved_at']),
        alasanPenolakan: m['alasan_penolakan'] as String?,
        petugasId: m['petugas_id'] as String?,
        assignedAt: _tanggal(m['assigned_at']),
        selesaiAt: _tanggal(m['selesai_at']),
        batasSlaAt: _tanggal(m['batas_sla_at']),
        isTepatWaktu: m['is_tepat_waktu'] as bool?,
        durasiTotalMenit: m['durasi_total_menit'] as int?,
        rating: m['rating'] as int?,
        createdAt: _tanggal(m['created_at']) ?? DateTime.now(),
        isAnonim: (m['is_anonim'] as bool?) ?? false,
        alasanPenangguhan: m['alasan_penangguhan'] as String?,
        ditangguhkanAt: _tanggal(m['ditangguhkan_at']),
        caraPenyelesaian: m['cara_penyelesaian'] as String?,
        pelaporNama: m['pelapor_nama'] as String?,
        pelaporHp: m['pelapor_hp'] as String?,
        pelaporAlamat: m['pelapor_alamat'] as String?,
        opdNama: m['opd_nama'] as String? ??
            (m['opd'] is Map ? (m['opd'] as Map)['nama'] as String? : null),
        jumlahPetugas: (m['jumlah_petugas'] as num?)?.toInt() ?? 0,
      );

  bool get selesai => status == 'selesai';
  bool get ditolak => status == 'ditolak';
  bool get ditangguhkan => status == 'ditangguhkan';
  bool get dikerjakan => status == 'dikerjakan' || status == 'diproses';
  bool get aduanBaru =>
      status == 'diterima' || status == 'menunggu_verifikasi';
  bool get diteruskan => status == 'diteruskan';

  /// Sudah tidak bergerak lagi.
  bool get tertutup =>
      status == 'selesai' || status == 'ditolak' || status == 'dibatalkan';

  /// Aduan masih di meja Dinas Kominfo, belum didisposisikan ke SKPD.
  bool get menungguDisposisi => opdId == null && aduanBaru;
  bool get menunggu => menungguDisposisi;
  bool get sudahDisposisi => opdId != null;

  bool get diselesaikanDiKantor => caraPenyelesaian == 'kantor';

  String get labelStatus => _labelStatus(status);

  static String _labelStatus(String s) {
    switch (s) {
      case 'diterima':
      case 'menunggu_verifikasi':
        return 'Aduan Baru';
      case 'diteruskan':
        return 'Diteruskan ke OPD';
      case 'dikerjakan':
      case 'diproses':
        return 'Dikerjakan';
      case 'ditangguhkan':
        return 'Ditangguhkan';
      case 'selesai':
        return 'Selesai';
      case 'ditolak':
        return 'Ditolak';
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        return s;
    }
  }

  String get koordinat =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

  String get labelPrioritas {
    switch (prioritas) {
      case 'darurat':
        return 'Darurat';
      case 'penting':
        return 'Penting';
      default:
        return 'Umum';
    }
  }
}

/// Foto laporan (`public.laporan_foto`).
class FotoLaporan {
  const FotoLaporan({required this.id, required this.url, this.urutan = 0});

  final String id;
  final String url;
  final int urutan;

  factory FotoLaporan.fromMap(Map<String, dynamic> m) => FotoLaporan(
        id: m['id'] as String,
        url: (m['url'] as String?) ?? '',
        urutan: (m['urutan'] as int?) ?? 0,
      );
}

/// Satu baris riwayat status (`public.laporan_riwayat`).
class RiwayatLaporan {
  const RiwayatLaporan({
    required this.id,
    required this.statusBaru,
    required this.createdAt,
    this.statusLama,
    this.catatan,
  });

  final String id;
  final String? statusLama;
  final String statusBaru;
  final String? catatan;
  final DateTime createdAt;

  factory RiwayatLaporan.fromMap(Map<String, dynamic> m) => RiwayatLaporan(
        id: m['id'] as String,
        statusLama: m['status_lama'] as String?,
        statusBaru: (m['status_baru'] as String?) ?? '-',
        catatan: m['catatan'] as String?,
        createdAt:
            DateTime.tryParse('${m['created_at']}') ?? DateTime.now(),
      );
}

/// Penyelesaian oleh pegawai OPD (`public.penyelesaian`) + relasi.
class Penyelesaian {
  const Penyelesaian({
    required this.id,
    required this.laporanId,
    required this.deskripsi,
    required this.latitude,
    required this.longitude,
    required this.isFinal,
    required this.createdAt,
    this.alamatLokasi,
    this.akurasiMeter,
    this.petugasNama,
    this.petugasAvatar,
    this.opdNama,
    this.opdSingkatan,
    this.foto = const [],
    this.laporanNomor,
    this.laporanJudul,
  });

  final String id;
  final String laporanId;
  final String deskripsi;
  final double latitude;
  final double longitude;
  final double? akurasiMeter;
  final String? alamatLokasi;
  final bool isFinal;
  final DateTime createdAt;

  final String? petugasNama;
  final String? petugasAvatar;
  final String? opdNama;
  final String? opdSingkatan;
  final List<String> foto;

  final String? laporanNomor;
  final String? laporanJudul;

  static const String kolomSelect =
      'id, laporan_id, deskripsi, latitude, longitude, akurasi_meter, '
      'alamat_lokasi, is_final, created_at, '
      'petugas:petugas_id(nama_lengkap, avatar_url), '
      'opd:opd_id(nama, singkatan), '
      'penyelesaian_foto(url, urutan), '
      'laporan:laporan_id(nomor_tiket, judul)';

  factory Penyelesaian.fromMap(Map<String, dynamic> m) {
    final petugas = m['petugas'];
    final opd = m['opd'];
    final laporan = m['laporan'];
    final fotoRaw = (m['penyelesaian_foto'] as List?) ?? const [];
    final foto = fotoRaw
        .whereType<Map>()
        .map((e) => '${e['url']}')
        .where((e) => e.isNotEmpty && e != 'null')
        .toList();

    return Penyelesaian(
      id: m['id'] as String,
      laporanId: m['laporan_id'] as String,
      deskripsi: (m['deskripsi'] as String?) ?? '',
      latitude: Laporan._double(m['latitude']),
      longitude: Laporan._double(m['longitude']),
      akurasiMeter:
          m['akurasi_meter'] == null ? null : Laporan._double(m['akurasi_meter']),
      alamatLokasi: m['alamat_lokasi'] as String?,
      isFinal: (m['is_final'] as bool?) ?? false,
      createdAt: DateTime.tryParse('${m['created_at']}') ?? DateTime.now(),
      petugasNama: petugas is Map ? petugas['nama_lengkap'] as String? : null,
      petugasAvatar: petugas is Map ? petugas['avatar_url'] as String? : null,
      opdNama: opd is Map ? opd['nama'] as String? : null,
      opdSingkatan: opd is Map ? opd['singkatan'] as String? : null,
      foto: foto,
      laporanNomor: laporan is Map ? laporan['nomor_tiket'] as String? : null,
      laporanJudul: laporan is Map ? laporan['judul'] as String? : null,
    );
  }

  String get koordinat =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

  String get pelaksana => petugasNama ?? 'Petugas OPD';
  String get instansi => opdNama ?? opdSingkatan ?? '-';
}
