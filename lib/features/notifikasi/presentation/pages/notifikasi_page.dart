// lib/features/notifikasi/presentation/pages/notifikasi_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../data/notifikasi_model.dart';
import '../providers/notifikasi_providers.dart';

Future<void> bukaNotifikasi(BuildContext context) => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const NotifikasiPage()),
    );

class NotifikasiPage extends ConsumerWidget {
  const NotifikasiPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(notifikasiProvider);
    final belum = ref.watch(jumlahNotifikasiBaruProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pemberitahuan'),
        actions: [
          if (belum > 0)
            TextButton(
              onPressed: () => ref.read(tandaiSemuaNotifikasiProvider)(),
              child: const Text(
                'Tandai semua',
                style: TextStyle(color: Colors.white, fontSize: 12.5),
              ),
            ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('$e', textAlign: TextAlign.center),
          ),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.notifications_off_outlined,
                        size: 52, color: AppTheme.teksLembut),
                    SizedBox(height: 12),
                    Text(
                      'Belum ada pemberitahuan.',
                      style: TextStyle(color: AppTheme.teksLembut),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 9),
            itemBuilder: (context, i) => _KartuNotifikasi(notifikasi: list[i]),
          );
        },
      ),
    );
  }
}

class _KartuNotifikasi extends ConsumerWidget {
  const _KartuNotifikasi({required this.notifikasi});

  final Notifikasi notifikasi;

  IconData get _ikon => switch (notifikasi.tipe) {
        'laporan' => Icons.assignment_outlined,
        'ucapan' => Icons.campaign_outlined,
        'informasi' => Icons.article_outlined,
        _ => Icons.notifications_none,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = notifikasi;
    final warna = n.darurat
        ? AppTheme.merah
        : switch (n.tipe) {
            'ucapan' => AppTheme.emasTua,
            'informasi' => AppTheme.primerTerang,
            _ => AppTheme.primer,
          };

    return Material(
      color: n.isRead ? AppTheme.kartu : AppTheme.primerMuda,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: n.isRead ? null : () => ref.read(tandaiNotifikasiProvider)(n.id),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: warna.withAlpha(30),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(_ikon, size: 19, color: warna),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      n.judul,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.25,
                        fontWeight:
                            n.isRead ? FontWeight.w600 : FontWeight.w800,
                        color: n.darurat ? AppTheme.merah : AppTheme.teks,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      n.isi,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: AppTheme.teksLembut,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      waktuLalu(n.createdAt),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.teksLembut,
                      ),
                    ),
                  ],
                ),
              ),
              if (!n.isRead)
                Container(
                  width: 9,
                  height: 9,
                  margin: const EdgeInsets.only(left: 6, top: 4),
                  decoration: const BoxDecoration(
                    color: AppTheme.merah,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
