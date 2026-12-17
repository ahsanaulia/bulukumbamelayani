// lib/features/pegawai/presentation/pages/daftar_tugas_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../laporan/data/laporan_models.dart';
import '../../../laporan/presentation/pages/daftar_aduan_page.dart'
    show BadgeStatus, BadgePrioritas;
import '../providers/tugas_providers.dart';
import 'detail_tugas_page.dart';

/// Daftar tugas petugas — realtime, tanpa perlu refresh.
class DaftarTugasPage extends ConsumerStatefulWidget {
  const DaftarTugasPage({super.key});

  @override
  ConsumerState<DaftarTugasPage> createState() => _DaftarTugasPageState();
}

class _DaftarTugasPageState extends ConsumerState<DaftarTugasPage> {
  String _saring = 'aktif'; // aktif | semua | selesai

  @override
  Widget build(BuildContext context) {
    final sumber = ref.watch(laporanOpdSayaProvider);
    final semua = ref.watch(tugasSayaProvider);
    final foto = ref.watch(fotoUtamaTugasProvider).valueOrNull ?? const {};

    if (sumber.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (sumber.hasError) {
      return _Kosong(
        ikon: Icons.error_outline,
        judul: 'Tugas tidak dapat dimuat',
        catatan: pesanTugasError(sumber.error!),
      );
    }

    final list = switch (_saring) {
          'selesai' => semua.where((l) => l.status == 'selesai').toList(),
          'semua' => semua,
          _ => semua
              .where((l) =>
                  l.status != 'selesai' &&
                  l.status != 'ditolak' &&
                  l.status != 'dibatalkan')
              .toList(),
        };

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                  ),
                  segments: [
                    ButtonSegment(
                      value: 'aktif',
                      label: Text('Aktif (${semua.where((l) => l.status != 'selesai' && l.status != 'ditolak' && l.status != 'dibatalkan').length})'),
                    ),
                    ButtonSegment(
                      value: 'selesai',
                      label: Text(
                          'Selesai (${semua.where((l) => l.status == 'selesai').length})'),
                    ),
                    const ButtonSegment(value: 'semua', label: Text('Semua')),
                  ],
                  selected: {_saring},
                  onSelectionChanged: (v) =>
                      setState(() => _saring = v.first),
                ),
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? const _Kosong(
                      ikon: Icons.assignment_turned_in_outlined,
                      judul: 'Belum ada tugas',
                      catatan:
                          'Tugas akan muncul di sini begitu admin OPD menugaskan '
                          'sebuah aduan kepada Anda — otomatis, tanpa refresh.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 100),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => KartuTugas(
                        laporan: list[i],
                        fotoUrl: foto[list[i].id],
                      ),
                    ),
            ),
          ],
    );
  }
}

class KartuTugas extends StatelessWidget {
  const KartuTugas({super.key, required this.laporan, this.fotoUrl});

  final Laporan laporan;
  final String? fotoUrl;

  @override
  Widget build(BuildContext context) {
    final l = laporan;
    final darurat = l.prioritas == 'darurat';
    final terlambat = l.batasSlaAt != null &&
        l.status != 'selesai' &&
        DateTime.now().isAfter(l.batasSlaAt!);

    return Material(
      color: AppTheme.kartu,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => bukaDetailTugas(context, l.id),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: darurat ? AppTheme.merah.withAlpha(90) : AppTheme.garis,
              width: darurat ? 1.4 : 1,
            ),
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 68,
                  height: 68,
                  child: fotoUrl == null
                      ? Container(
                          color: AppTheme.primerMuda,
                          child: const Icon(Icons.photo_outlined,
                              color: AppTheme.primerTerang),
                        )
                      : Image.network(
                          fotoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: AppTheme.primerMuda,
                            child: const Icon(Icons.broken_image_outlined,
                                color: AppTheme.primerTerang),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.nomorTiket ?? '-',
                            style: const TextStyle(
                              fontSize: 10.5,
                              letterSpacing: 0.4,
                              color: AppTheme.teksLembut,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        BadgeStatus(status: l.status),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l.judul,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                        color: AppTheme.teks,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        BadgePrioritas(prioritas: l.prioritas),
                        if (terlambat)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.merah.withAlpha(28),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'LEWAT BATAS',
                              style: TextStyle(
                                fontSize: 9.5,
                                color: AppTheme.merah,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        Text(
                          waktuLalu(l.createdAt),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.teksLembut,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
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
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 54, color: AppTheme.teksLembut),
            const SizedBox(height: 14),
            Text(
              judul,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.teks,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              catatan,
              textAlign: TextAlign.center,
              style: const TextStyle(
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
}
