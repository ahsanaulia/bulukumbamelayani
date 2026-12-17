// lib/features/notifikasi/data/notifikasi_model.dart

/// Baris `public.notifikasi`.
class Notifikasi {
  const Notifikasi({
    required this.id,
    required this.judul,
    required this.isi,
    required this.tipe,
    required this.isRead,
    required this.createdAt,
    this.refId,
    this.refTabel,
  });

  final String id;
  final String judul;
  final String isi;
  final String tipe; // laporan | ucapan | informasi | umum
  final bool isRead;
  final String? refId;
  final String? refTabel;
  final DateTime createdAt;

  factory Notifikasi.fromMap(Map<String, dynamic> m) => Notifikasi(
        id: m['id'] as String,
        judul: (m['judul'] as String?) ?? '',
        isi: (m['isi'] as String?) ?? '',
        tipe: (m['tipe'] as String?) ?? 'umum',
        isRead: (m['is_read'] as bool?) ?? false,
        refId: m['ref_id'] as String?,
        refTabel: m['ref_tabel'] as String?,
        createdAt:
            DateTime.tryParse('${m['created_at']}') ?? DateTime.now(),
      );

  bool get darurat => judul.toUpperCase().startsWith('DARURAT');
}
