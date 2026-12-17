// lib/features/ucapan/data/ucapan_model.dart

/// Ucapan Bupati yang diterima seorang warga
/// (gabungan `ucapan_penerima` + `ucapan`).
class UcapanSaya {
  final String penerimaId;
  final String ucapanId;
  final String tipe; // personal | komunal | broadcast
  final String judul;
  final String isi;
  final String? mediaUrl;
  final String? audioUrl;
  final bool isRead;
  final DateTime? readAt;
  final DateTime? publishedAt;
  final DateTime createdAt;

  const UcapanSaya({
    required this.penerimaId,
    required this.ucapanId,
    required this.tipe,
    required this.judul,
    required this.isi,
    required this.createdAt,
    this.mediaUrl,
    this.audioUrl,
    this.isRead = false,
    this.readAt,
    this.publishedAt,
  });

  static const String kolomSelect =
      'id, is_read, read_at, created_at, '
      'ucapan:ucapan_id(id, tipe, judul, isi, media_url, audio_url, published_at)';

  /// Mengembalikan null bila baris ucapan tidak terbaca (mis. sudah dihapus).
  static UcapanSaya? fromMap(Map<String, dynamic> m) {
    final u = m['ucapan'];
    if (u is! Map) return null;
    return UcapanSaya(
      penerimaId: m['id'] as String,
      ucapanId: u['id'] as String,
      tipe: (u['tipe'] as String?) ?? 'broadcast',
      judul: (u['judul'] as String?) ?? '',
      isi: (u['isi'] as String?) ?? '',
      mediaUrl: u['media_url'] as String?,
      audioUrl: u['audio_url'] as String?,
      isRead: (m['is_read'] as bool?) ?? false,
      readAt: m['read_at'] == null
          ? null
          : DateTime.tryParse(m['read_at'] as String),
      publishedAt: u['published_at'] == null
          ? null
          : DateTime.tryParse(u['published_at'] as String),
      createdAt:
          DateTime.tryParse(m['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  DateTime get waktu => publishedAt ?? createdAt;

  String get labelTipe {
    switch (tipe) {
      case 'personal':
        return 'Khusus untuk Anda';
      case 'komunal':
        return 'Untuk warga sekelompok Anda';
      default:
        return 'Untuk seluruh warga';
    }
  }

  String get cuplikan {
    final bersih = isi.replaceAll(RegExp(r'\s+'), ' ').trim();
    return bersih.length <= 140 ? bersih : '${bersih.substring(0, 140)}…';
  }
}
