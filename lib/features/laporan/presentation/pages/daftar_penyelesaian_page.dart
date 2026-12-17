// lib/features/laporan/presentation/pages/daftar_penyelesaian_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../data/laporan_models.dart';
import '../providers/laporan_providers.dart';

class DaftarPenyelesaianPage extends ConsumerWidget {
  const DaftarPenyelesaianPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(penyelesaianSayaProvider);

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _Kosong(
        ikon: Icons.error_outline,
        judul: 'Gagal memuat penyelesaian',
        catatan: pesanLaporanError(e),
      ),
      data: (list) {
        if (list.isEmpty) {
          return const _Kosong(
            ikon: Icons.task_alt,
            judul: 'Belum ada penyelesaian',
            catatan: 'Bukti penyelesaian dari petugas OPD — foto, titik lokasi, '
                'dan waktu pengerjaan — akan muncul di sini.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(penyelesaianSayaProvider),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) =>
                KartuPenyelesaian(penyelesaian: list[i]),
          ),
        );
      },
    );
  }
}

// ============================================================
class KartuPenyelesaian extends StatelessWidget {
  const KartuPenyelesaian({
    super.key,
    required this.penyelesaian,
    this.ringkas = false,
  });

  final Penyelesaian penyelesaian;

  /// true saat dipakai di dalam halaman detail aduan
  /// (judul aduan tidak perlu diulang).
  final bool ringkas;

  @override
  Widget build(BuildContext context) {
    final p = penyelesaian;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.kartu,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.bayangan,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 4, color: p.isFinal ? AppTheme.hijau : AppTheme.emas),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!ringkas) ...[
                  Text(
                    p.laporanJudul ?? 'Aduan',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.teks,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    p.laporanNomor ?? '-',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.teksLembut,
                    ),
                  ),
                  const Divider(height: 20),
                ],

                // SIAPA & INSTANSI
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppTheme.primerMuda,
                      backgroundImage: p.petugasAvatar == null
                          ? null
                          : NetworkImage(p.petugasAvatar!),
                      child: p.petugasAvatar != null
                          ? null
                          : const Icon(
                              Icons.engineering,
                              color: AppTheme.primer,
                              size: 20,
                            ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.pelaksana,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.teks,
                            ),
                          ),
                          Text(
                            p.instansi,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.teksLembut,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: (p.isFinal ? AppTheme.hijau : AppTheme.emas)
                            .withAlpha(30),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        p.isFinal ? 'Selesai' : 'Progres',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: p.isFinal ? AppTheme.hijau : AppTheme.emasTua,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // KAPAN
                _Baris(
                  ikon: Icons.event_available,
                  teks: tanggalJamIndo(p.createdAt),
                  catatan: waktuLalu(p.createdAt),
                ),
                const SizedBox(height: 8),

                // LAT LONG PENYELESAIAN
                _Baris(
                  ikon: Icons.place_outlined,
                  teks: p.alamatLokasi ?? 'Titik penyelesaian',
                  catatan: p.akurasiMeter == null
                      ? p.koordinat
                      : '${p.koordinat} · ±${p.akurasiMeter!.round()} m',
                ),

                const SizedBox(height: 12),
                Text(
                  p.deskripsi,
                  style: const TextStyle(fontSize: 13.5, height: 1.55),
                ),

                // FOTO BUKTI
                if (p.foto.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 116,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: p.foto.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 9),
                      itemBuilder: (context, i) => GestureDetector(
                        onTap: () => _lihatFoto(context, p.foto[i]),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            p.foto[i],
                            width: 152,
                            height: 116,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              width: 152,
                              color: AppTheme.primerMuda,
                              child: const Icon(Icons.broken_image_outlined),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _lihatFoto(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: InteractiveViewer(
          child: Image.network(
            url,
            errorBuilder: (_, _, _) => const Padding(
              padding: EdgeInsets.all(40),
              child: Text('Gambar tidak dapat dimuat'),
            ),
          ),
        ),
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({required this.ikon, required this.teks, this.catatan});

  final IconData ikon;
  final String teks;
  final String? catatan;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(ikon, size: 17, color: AppTheme.primer),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                teks,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.teks,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (catatan != null)
                Text(
                  catatan!,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.teksLembut,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Kosong extends StatelessWidget {
  const _Kosong({
    required this.ikon,
    required this.judul,
    required this.catatan,
  });

  final IconData ikon;
  final String judul;
  final String catatan;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 20, 32, 100),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.primerMuda,
                borderRadius: BorderRadius.circular(24),
              ),
              alignment: Alignment.center,
              child: Icon(ikon, size: 36, color: AppTheme.primer),
            ),
            const SizedBox(height: 16),
            Text(
              judul,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.bold,
                color: AppTheme.teks,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              catatan,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.teksLembut, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
