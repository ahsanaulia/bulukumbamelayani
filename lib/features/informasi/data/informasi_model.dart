// lib/features/informasi/data/informasi_model.dart

/// Baris `public.informasi` — informasi umum & informasi pembangunan.
class Informasi {
  final String id;
  final String jenis; // umum | pembangunan
  final String judul;
  final String? ringkasan;
  final String isi;
  final String? coverUrl;
  final List<String> gambarUrls;
  final String? opdNama;
  final String? opdSingkatan;
  final bool isPinned;
  final DateTime? publishedAt;
  final int views;

  const Informasi({
    required this.id,
    required this.jenis,
    required this.judul,
    required this.isi,
    this.ringkasan,
    this.coverUrl,
    this.gambarUrls = const [],
    this.opdNama,
    this.opdSingkatan,
    this.isPinned = false,
    this.publishedAt,
    this.views = 0,
  });

  static const String kolomSelect =
      'id, jenis, judul, ringkasan, isi, cover_url, gambar_urls, '
      'is_pinned, published_at, views, opd:opd_id(nama, singkatan)';

  factory Informasi.fromMap(Map<String, dynamic> m) {
    final opd = m['opd'];
    return Informasi(
      id: m['id'] as String,
      jenis: (m['jenis'] as String?) ?? 'umum',
      judul: (m['judul'] as String?) ?? '',
      ringkasan: m['ringkasan'] as String?,
      isi: (m['isi'] as String?) ?? '',
      coverUrl: m['cover_url'] as String?,
      gambarUrls:
          (m['gambar_urls'] as List?)?.map((e) => e.toString()).toList() ??
              const [],
      opdNama: opd is Map ? opd['nama'] as String? : null,
      opdSingkatan: opd is Map ? opd['singkatan'] as String? : null,
      isPinned: (m['is_pinned'] as bool?) ?? false,
      publishedAt: m['published_at'] == null
          ? null
          : DateTime.tryParse(m['published_at'] as String),
      views: (m['views'] as int?) ?? 0,
    );
  }

  bool get pembangunan => jenis == 'pembangunan';
  String get labelJenis => pembangunan ? 'Pembangunan' : 'Informasi Umum';
  String get sumber => opdSingkatan ?? opdNama ?? 'Pemkab Bulukumba';

  String get cuplikan {
    final teks = (ringkasan?.isNotEmpty == true ? ringkasan! : isi)
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return teks.length <= 120 ? teks : '${teks.substring(0, 120)}…';
  }
}
