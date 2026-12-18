// lib/features/auth/domain/entities/profil.dart

import 'app_role.dart';

/// Baris `public.profiles` + relasi wilayah/OPD/pekerjaan.
class Profil {
  final String id;
  final AppRole role;

  final String? nik;
  final String? nip;
  final String namaLengkap;
  final String? avatarUrl;
  final String? jenisKelamin; // 'L' | 'P'
  final DateTime? tanggalLahir;
  final String? noHp;
  final String? email;

  final String? alamat;
  final String? rt;
  final String? rw;
  final String? desaId;
  final String? kecamatanId;
  final String? desaNama;
  final String? kecamatanNama;

  final String? pekerjaanId;
  final String? pekerjaanNama;
  final String? pekerjaanLain;

  final String? opdId;
  final String? opdNama;
  final String? opdSingkatan;
  final String? jabatan;

  final bool isActive;
  final bool isVerified;
  final String? statusPegawai; // null | 'menunggu' | 'disetujui' | 'ditolak'

  const Profil({
    required this.id,
    required this.role,
    required this.namaLengkap,
    this.nik,
    this.nip,
    this.avatarUrl,
    this.jenisKelamin,
    this.tanggalLahir,
    this.noHp,
    this.email,
    this.alamat,
    this.rt,
    this.rw,
    this.desaId,
    this.kecamatanId,
    this.desaNama,
    this.kecamatanNama,
    this.pekerjaanId,
    this.pekerjaanNama,
    this.pekerjaanLain,
    this.opdId,
    this.opdNama,
    this.opdSingkatan,
    this.jabatan,
    this.isActive = true,
    this.isVerified = false,
    this.statusPegawai,
  });

  /// Kolom + embed yang diambil dari PostgREST.
  static const String kolomSelect =
      '*, desa:desa_id(nama), kecamatan:kecamatan_id(nama), '
      'opd:opd_id(nama, singkatan), pekerjaan:pekerjaan_id(nama)';

  static String? _nama(dynamic relasi) {
    if (relasi is Map) return relasi['nama'] as String?;
    return null;
  }

  factory Profil.fromMap(Map<String, dynamic> map) {
    final opd = map['opd'];
    return Profil(
      id: map['id'] as String,
      role: AppRole.fromDb(map['role'] as String?),
      nik: map['nik'] as String?,
      nip: map['nip'] as String?,
      namaLengkap: (map['nama_lengkap'] as String?) ?? '-',
      avatarUrl: map['avatar_url'] as String?,
      jenisKelamin: map['jenis_kelamin'] as String?,
      tanggalLahir: map['tanggal_lahir'] == null
          ? null
          : DateTime.tryParse(map['tanggal_lahir'] as String),
      noHp: map['no_hp'] as String?,
      email: map['email'] as String?,
      alamat: map['alamat'] as String?,
      rt: map['rt'] as String?,
      rw: map['rw'] as String?,
      desaId: map['desa_id'] as String?,
      kecamatanId: map['kecamatan_id'] as String?,
      desaNama: _nama(map['desa']),
      kecamatanNama: _nama(map['kecamatan']),
      pekerjaanId: map['pekerjaan_id'] as String?,
      pekerjaanNama: _nama(map['pekerjaan']),
      pekerjaanLain: map['pekerjaan_lain'] as String?,
      opdId: map['opd_id'] as String?,
      opdNama: opd is Map ? opd['nama'] as String? : null,
      opdSingkatan: opd is Map ? opd['singkatan'] as String? : null,
      jabatan: map['jabatan'] as String?,
      isActive: (map['is_active'] as bool?) ?? true,
      isVerified: (map['is_verified'] as bool?) ?? false,
      statusPegawai: map['status_pegawai'] as String?,
    );
  }

  /// "Desa Caile, Kec. Ujung Bulu"
  String get alamatRingkas {
    final bagian = <String>[];
    if (desaNama != null) bagian.add(desaNama!);
    if (kecamatanNama != null) bagian.add('Kec. $kecamatanNama');
    return bagian.isEmpty ? (alamat ?? '-') : bagian.join(', ');
  }

  String get pekerjaanTampil =>
      pekerjaanNama ?? (pekerjaanLain?.isNotEmpty == true ? pekerjaanLain! : '-');

  String get inisial {
    final kata = namaLengkap.trim().split(RegExp(r'\s+'));
    if (kata.isEmpty || kata.first.isEmpty) return '?';
    if (kata.length == 1) return kata.first.substring(0, 1).toUpperCase();
    return (kata.first.substring(0, 1) + kata[1].substring(0, 1)).toUpperCase();
  }

  int? get umur {
    if (tanggalLahir == null) return null;
    final kini = DateTime.now();
    var u = kini.year - tanggalLahir!.year;
    final ulangTahunBelumLewat = kini.month < tanggalLahir!.month ||
        (kini.month == tanggalLahir!.month && kini.day < tanggalLahir!.day);
    if (ulangTahunBelumLewat) u--;
    return u;
  }
}
