// lib/features/pegawai/presentation/pages/daftar_penyelesaian_pegawai_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/theme/app_theme.dart';
import '../../../laporan/presentation/pages/daftar_penyelesaian_page.dart'
    show KartuPenyelesaian;
import '../providers/tugas_providers.dart';

/// Riwayat penyelesaian yang dikirim petugas ini — realtime.
class DaftarPenyelesaianPegawaiPage extends ConsumerWidget {
  const DaftarPenyelesaianPegawaiPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(penyelesaianPegawaiProvider);

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Text(pesanTugasError(e), textAlign: TextAlign.center),
        ),
      ),
      data: (list) {
        if (list.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.fact_check_outlined,
                      size: 54, color: AppTheme.teksLembut),
                  SizedBox(height: 14),
                  Text(
                    'Belum ada penyelesaian',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.teks,
                    ),
                  ),
                  SizedBox(height: 7),
                  Text(
                    'Setiap penyelesaian yang Anda kirim beserta foto bukti '
                    'dan titik lokasinya akan tersimpan di sini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.teksLembut,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(penyelesaianPegawaiProvider),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 100),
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
