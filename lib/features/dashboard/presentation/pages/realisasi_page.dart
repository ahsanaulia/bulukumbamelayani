// lib/features/dashboard/presentation/pages/realisasi_page.dart

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../auth/domain/entities/app_role.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../laporan/presentation/pages/daftar_penyelesaian_page.dart'
    show KartuPenyelesaian;
import '../providers/monitor_providers.dart';
import '../widgets/monitor_widgets.dart';

class RealisasiPage extends ConsumerWidget {
  const RealisasiPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lebar = layarLebar(context);
    final role = ref.watch(roleProvider) ?? AppRole.adminOpd;
    final r = ref.watch(ringkasanProvider);
    final async = ref.watch(penyelesaianMonitorProvider);

    return ListView(
      padding: EdgeInsets.all(lebar ? 20 : 14),
      children: [
        const Text(
          'Realisasi penyelesaian aduan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppTheme.teks,
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'Bukti kerja petugas: uraian, titik lokasi, dan foto penyelesaian.',
          style: TextStyle(fontSize: 12, color: AppTheme.teksLembut),
        ),
        const SizedBox(height: 14),
        FilterMonitor(
          pakaiDropdownOpd: role.lintasOpd,
          pakaiToggleVerifikasi: false,
        ),
        const SizedBox(height: 16),
        GridStat(
          kartu: [
            KartuStat(
              judul: 'Aduan selesai',
              nilai: '${r.selesai}',
              ikon: Icons.task_alt,
              warna: AppTheme.hijau,
              catatan: '${r.persenSelesai.toStringAsFixed(0)}% dari total',
            ),
            KartuStat(
              judul: 'Sedang dikerjakan',
              nilai: '${r.dikerjakan}',
              ikon: Icons.engineering_outlined,
              warna: AppTheme.ungu,
            ),
            KartuStat(
              judul: 'Tepat waktu',
              nilai: '${r.tepatWaktu}',
              ikon: Icons.verified,
              warna: AppTheme.primer,
              catatan: '${r.terlambat} melewati batas',
            ),
            KartuStat(
              judul: 'Rata-rata penanganan',
              nilai: r.rataJamSelesai == 0
                  ? '-'
                  : '${r.rataJamSelesai.toStringAsFixed(1)} j',
              ikon: Icons.timer_outlined,
              warna: AppTheme.emasTua,
            ),
          ],
        ),
        const SizedBox(height: 18),
        const _GrafikRealisasiOpd(),
        const SizedBox(height: 18),
        const Text(
          'Daftar penyelesaian',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: AppTheme.primer,
          ),
        ),
        const SizedBox(height: 10),
        async.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => PesanKosongMonitor(
            ikon: Icons.error_outline,
            judul: 'Gagal memuat penyelesaian',
            catatan: '$e',
          ),
          data: (list) {
            final opdFilter = ref.watch(opdTerpilihProvider);
            final idTersaring = ref
                .watch(laporanTersaringProvider)
                .map((l) => l.id)
                .toSet();
            final tampil = list
                .where((p) => idTersaring.contains(p.laporanId))
                .toList();

            if (tampil.isEmpty) {
              return PesanKosongMonitor(
                ikon: Icons.task_alt,
                judul: 'Belum ada penyelesaian',
                catatan: opdFilter == null
                    ? 'Penyelesaian dari petugas OPD akan muncul di sini '
                        'secara realtime.'
                    : 'Belum ada penyelesaian untuk OPD yang dipilih.',
              );
            }

            if (lebar) {
              return LayoutBuilder(
                builder: (context, c) {
                  final kolom = c.maxWidth > 1250 ? 3 : 2;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: tampil.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: kolom,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      mainAxisExtent: 400,
                    ),
                    itemBuilder: (context, i) => SingleChildScrollView(
                      child: KartuPenyelesaian(penyelesaian: tampil[i]),
                    ),
                  );
                },
              );
            }

            return Column(
              children: [
                for (final p in tampil)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: KartuPenyelesaian(penyelesaian: p),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

// ============================================================
// GRAFIK: masuk vs selesai per OPD
// ============================================================
class _GrafikRealisasiOpd extends ConsumerWidget {
  const _GrafikRealisasiOpd();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stat = ref.watch(statistikOpdProvider).take(7).toList();
    if (stat.isEmpty) {
      return const Panel(
        judul: 'Realisasi per OPD',
        anak: Padding(
          padding: EdgeInsets.symmetric(vertical: 26),
          child: Center(
            child: Text(
              'Belum ada data untuk digambarkan.',
              style: TextStyle(color: AppTheme.teksLembut, fontSize: 12.5),
            ),
          ),
        ),
      );
    }

    final maks = stat
        .map((s) => s.total)
        .reduce((a, b) => a > b ? a : b)
        .toDouble();

    return Panel(
      judul: 'Realisasi per OPD',
      catatan: 'Batang biru = aduan masuk, hijau = sudah diselesaikan',
      anak: Column(
        children: [
          SizedBox(
            height: 250,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maks * 1.25,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: AppTheme.garis,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: true, reservedSize: 30),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 46,
                      getTitlesWidget: (nilai, meta) {
                        final i = nilai.toInt();
                        if (i < 0 || i >= stat.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Transform.rotate(
                            angle: -0.5,
                            child: Text(
                              stat[i].singkatan,
                              style: const TextStyle(
                                fontSize: 9.5,
                                color: AppTheme.teksLembut,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < stat.length; i++)
                    BarChartGroupData(
                      x: i,
                      barsSpace: 4,
                      barRods: [
                        BarChartRodData(
                          toY: stat[i].total.toDouble(),
                          width: 12,
                          color: AppTheme.primerTerang,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                        BarChartRodData(
                          toY: stat[i].selesai.toDouble(),
                          width: 12,
                          color: AppTheme.hijau,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 16,
            children: [
              _Titik(warna: AppTheme.primerTerang, teks: 'Aduan masuk'),
              _Titik(warna: AppTheme.hijau, teks: 'Selesai'),
              Text(
                'Rata-rata tercepat: '
                '${_tercepat(ref)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.teksLembut,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _tercepat(WidgetRef ref) {
    final t = ref.watch(opdTercepatProvider);
    if (t.isEmpty) return '-';
    return '${t.first.singkatan} · '
        '${durasiMenit((t.first.rataJam * 60).round())}';
  }
}

class _Titik extends StatelessWidget {
  const _Titik({required this.warna, required this.teks});

  final Color warna;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: warna,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          teks,
          style: const TextStyle(fontSize: 11, color: AppTheme.teksLembut),
        ),
      ],
    );
  }
}
