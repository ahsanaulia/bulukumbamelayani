// lib/features/master/data/master_models.dart

/// Identitas kabupaten — state global aplikasi (tabel `daerah`).
class Daerah {
  final String id;
  final String namaKabupaten;
  final String namaAplikasi;
  final String? logoUrl;
  final String? namaBupati;
  final String? panggilanBupati;
  final String? fotoBupatiUrl;
  final String? motto;
  final String? warnaPrimer;

  const Daerah({
    required this.id,
    required this.namaKabupaten,
    required this.namaAplikasi,
    this.logoUrl,
    this.namaBupati,
    this.panggilanBupati,
    this.fotoBupatiUrl,
    this.motto,
    this.warnaPrimer,
  });

  factory Daerah.fromMap(Map<String, dynamic> m) => Daerah(
        id: m['id'] as String,
        namaKabupaten: (m['nama_kabupaten'] as String?) ?? 'Kabupaten Bulukumba',
        namaAplikasi: (m['nama_aplikasi'] as String?) ?? 'Lapor Bulukumba',
        logoUrl: m['logo_url'] as String?,
        namaBupati: m['nama_bupati'] as String?,
        panggilanBupati: m['panggilan_bupati'] as String?,
        fotoBupatiUrl: m['foto_bupati_url'] as String?,
        motto: m['motto'] as String?,
        warnaPrimer: m['warna_primer'] as String?,
      );

  String get sapaanBupati =>
      (panggilanBupati?.isNotEmpty == true ? panggilanBupati : namaBupati) ??
      'Bupati';
}

class Kecamatan {
  final String id;
  final String nama;
  const Kecamatan({required this.id, required this.nama});

  factory Kecamatan.fromMap(Map<String, dynamic> m) =>
      Kecamatan(id: m['id'] as String, nama: m['nama'] as String);
}

class Desa {
  final String id;
  final String kecamatanId;
  final String nama;
  final String jenis; // desa | kelurahan

  const Desa({
    required this.id,
    required this.kecamatanId,
    required this.nama,
    required this.jenis,
  });

  factory Desa.fromMap(Map<String, dynamic> m) => Desa(
        id: m['id'] as String,
        kecamatanId: m['kecamatan_id'] as String,
        nama: m['nama'] as String,
        jenis: (m['jenis'] as String?) ?? 'desa',
      );

  String get namaLengkap =>
      jenis == 'kelurahan' ? 'Kel. $nama' : 'Desa $nama';
}

class Pekerjaan {
  final String id;
  final String nama;
  const Pekerjaan({required this.id, required this.nama});

  factory Pekerjaan.fromMap(Map<String, dynamic> m) =>
      Pekerjaan(id: m['id'] as String, nama: m['nama'] as String);
}

class Opd {
  final String id;
  final String nama;
  final String? singkatan;
  final String? kode;
  final String? logoUrl;
  final bool isKominfo;
  final bool bisaDitag;
  final double? latitude;
  final double? longitude;
  final String? alamat;

  const Opd({
    required this.id,
    required this.nama,
    this.singkatan,
    this.kode,
    this.logoUrl,
    this.isKominfo = false,
    this.bisaDitag = true,
    this.latitude,
    this.longitude,
    this.alamat,
  });

  factory Opd.fromMap(Map<String, dynamic> m) => Opd(
        id: m['id'] as String,
        nama: m['nama'] as String,
        singkatan: m['singkatan'] as String?,
        kode: m['kode'] as String?,
        logoUrl: m['logo_url'] as String?,
        isKominfo: (m['is_kominfo'] as bool?) ?? false,
        bisaDitag: (m['bisa_ditag'] as bool?) ?? true,
        latitude: (m['latitude'] as num?)?.toDouble(),
        longitude: (m['longitude'] as num?)?.toDouble(),
        alamat: m['alamat'] as String?,
      );

  String get tampil => singkatan?.isNotEmpty == true ? singkatan! : nama;

  /// Koordinat kantor terisi — dipakai sebagai lokasi penyelesaian di
  /// kantor (bukan GPS lapangan).
  bool get punyaKoordinat => latitude != null && longitude != null;
}

/// Kategori aduan (tabel `kategori_laporan`) — satu-satunya pilihan warga.
/// Tidak terikat OPD; penentuan SKPD dilakukan Dinas Kominfo lewat disposisi.
class KategoriLaporan {
  final String id;
  final String kode;
  final String nama;
  final String? deskripsi;
  final String? ikon;
  final String? warna;
  final String? contoh;
  final int slaDaruratJam;
  final int slaPentingJam;
  final int slaUmumJam;

  const KategoriLaporan({
    required this.id,
    required this.kode,
    required this.nama,
    this.deskripsi,
    this.ikon,
    this.warna,
    this.contoh,
    this.slaDaruratJam = 24,
    this.slaPentingJam = 72,
    this.slaUmumJam = 168,
  });

  factory KategoriLaporan.fromMap(Map<String, dynamic> m) => KategoriLaporan(
        id: m['id'] as String,
        kode: (m['kode'] as String?) ?? '',
        nama: (m['nama'] as String?) ?? '',
        deskripsi: m['deskripsi'] as String?,
        ikon: m['ikon'] as String?,
        warna: m['warna'] as String?,
        contoh: m['contoh'] as String?,
        slaDaruratJam: (m['sla_darurat_jam'] as int?) ?? 24,
        slaPentingJam: (m['sla_penting_jam'] as int?) ?? 72,
        slaUmumJam: (m['sla_umum_jam'] as int?) ?? 168,
      );

  int slaJam(String prioritas) => switch (prioritas) {
        'darurat' => slaDaruratJam,
        'penting' => slaPentingJam,
        _ => slaUmumJam,
      };
}

/// Jenis laporan (tabel `jenis_laporan`) — ARSIP, tidak dipakai aplikasi warga.
class JenisLaporan {
  final String id;
  final String nama;
  final String? deskripsi;
  final String? iconUrl;
  final String? warna;
  final String opdId;
  final String? opdNama;
  final String? opdSingkatan;
  final int slaDaruratJam;
  final int slaPentingJam;
  final int slaUmumJam;

  const JenisLaporan({
    required this.id,
    required this.nama,
    required this.opdId,
    this.deskripsi,
    this.iconUrl,
    this.warna,
    this.opdNama,
    this.opdSingkatan,
    this.slaDaruratJam = 24,
    this.slaPentingJam = 72,
    this.slaUmumJam = 168,
  });

  factory JenisLaporan.fromMap(Map<String, dynamic> m) {
    final opd = m['opd'];
    return JenisLaporan(
      id: m['id'] as String,
      nama: m['nama'] as String,
      deskripsi: m['deskripsi'] as String?,
      iconUrl: m['icon_url'] as String?,
      warna: m['warna'] as String?,
      opdId: m['opd_id'] as String,
      opdNama: opd is Map ? opd['nama'] as String? : null,
      opdSingkatan: opd is Map ? opd['singkatan'] as String? : null,
      slaDaruratJam: (m['sla_darurat_jam'] as int?) ?? 24,
      slaPentingJam: (m['sla_penting_jam'] as int?) ?? 72,
      slaUmumJam: (m['sla_umum_jam'] as int?) ?? 168,
    );
  }

  String get opdTampil => opdSingkatan ?? opdNama ?? '-';

  int slaJam(String prioritas) {
    switch (prioritas) {
      case 'darurat':
        return slaDaruratJam;
      case 'penting':
        return slaPentingJam;
      default:
        return slaUmumJam;
    }
  }
}
