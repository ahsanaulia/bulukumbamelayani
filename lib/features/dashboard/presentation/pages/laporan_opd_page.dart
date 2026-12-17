// lib/features/dashboard/presentation/pages/laporan_opd_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/theme/app_theme.dart';
import '../../../auth/domain/entities/app_role.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/monitor_providers.dart';
import '../widgets/monitor_widgets.dart';
import 'control_page.dart' show PanelKontrol;

class LaporanOpdPage extends ConsumerWidget {
  const LaporanOpdPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lebar = layarLebar(context);
    final role = ref.watch(roleProvider) ?? AppRole.adminOpd;
    final profil = ref.watch(profilProvider).valueOrNull;
    final list = ref.watch(laporanTersaringProvider);
    final foto = ref.watch(fotoUtamaMonitorProvider).valueOrNull ?? const {};

    final isi = ListView(
      padding: EdgeInsets.all(lebar ? 20 : 14),
      children: [
        Text(
          role.lintasOpd
              ? 'Laporan masyarakat seluruh kabupaten'
              : 'Laporan masyarakat untuk ${profil?.opdNama ?? 'OPD Anda'}',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppTheme.teks,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          role.lintasOpd
              ? 'Pilih OPD pada dropdown untuk menyaring.'
              : 'Termasuk aduan yang menandai OPD Anda sebagai OPD pendukung.',
          style: const TextStyle(fontSize: 12, color: AppTheme.teksLembut),
        ),
        const SizedBox(height: 14),
        FilterMonitor(pakaiDropdownOpd: role.lintasOpd),
        const SizedBox(height: 16),
        const SizedBox(height: 18),
        if (role.lintasOpd) ...[
          const _RingkasanPerOpd(),
          const SizedBox(height: 18),
        ],
        Text(
          'Daftar aduan (${list.length})',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: AppTheme.primer,
          ),
        ),
        const SizedBox(height: 10),
        if (list.isEmpty)
          const PesanKosongMonitor(
            ikon: Icons.inbox_outlined,
            judul: 'Belum ada aduan',
            catatan: 'Tidak ada aduan yang cocok dengan filter saat ini.',
          )
        else
          for (final l in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: BarisLaporanMonitor(
                laporan: l,
                fotoUrl: foto[l.id],
                tampilkanOpd: role.lintasOpd,
                // Detail dibuka sebagai halaman tersendiri, bukan panel kanan.
                onTap: () => bukaDetailAduanDasbor(context, l.id,
                    judul: l.nomorTiket ?? 'Detail Aduan'),
              ),
            ),
      ],
    );

    return isi;
  }
}

/// Membuka detail aduan sebagai halaman penuh dengan tombol kembali.
Future<void> bukaDetailAduanDasbor(
  BuildContext context,
  String laporanId, {
  String judul = 'Detail Aduan',
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        backgroundColor: AppTheme.latar,
        appBar: AppBar(title: Text(judul)),
        body: PanelKontrol(laporanId: laporanId),
      ),
    ),
  );
}

class _RingkasanPerOpd extends ConsumerWidget {
  const _RingkasanPerOpd();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stat = ref.watch(statistikOpdProvider);
    if (stat.isEmpty) return const SizedBox.shrink();

    return Panel(
      judul: 'Rekap per OPD',
      catatan: 'Diurutkan dari aduan terbanyak',
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
      anak: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columnSpacing: 26,
          headingRowHeight: 38,
          dataRowMinHeight: 40,
          dataRowMaxHeight: 48,
          columns: const [
            DataColumn(label: Text('OPD')),
            DataColumn(label: Text('Masuk'), numeric: true),
            DataColumn(label: Text('Aktif'), numeric: true),
            DataColumn(label: Text('Selesai'), numeric: true),
            DataColumn(label: Text('% Selesai'), numeric: true),
            DataColumn(label: Text('Rata-rata'), numeric: true),
          ],
          rows: [
            for (final s in stat)
              DataRow(
                onSelectChanged: (_) =>
                    ref.read(opdTerpilihProvider.notifier).state = s.opdId,
                cells: [
                  DataCell(
                    SizedBox(
                      width: 220,
                      child: Text(
                        s.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ),
                  DataCell(Text('${s.total}')),
                  DataCell(Text('${s.aktif}')),
                  DataCell(Text('${s.selesai}')),
                  DataCell(Text('${s.persenSelesai.toStringAsFixed(0)}%')),
                  DataCell(
                    Text(
                      s.jumlahBerdurasi == 0
                          ? '-'
                          : '${s.rataJam.toStringAsFixed(1)} jam',
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
