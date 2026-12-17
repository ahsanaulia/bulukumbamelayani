// lib/features/dashboard/presentation/widgets/monitor_widgets.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../laporan/data/laporan_models.dart';
import '../../../laporan/presentation/providers/laporan_providers.dart';
import '../../../master/presentation/providers/master_providers.dart';
import '../providers/monitor_providers.dart';

/// Lebar minimal agar dianggap layar lebar (desktop / tablet mendatar).
const double kLebarDesktop = 1000;

bool layarLebar(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= kLebarDesktop;

// ============================================================
// KARTU ANGKA
// ============================================================
class KartuStat extends StatelessWidget {
  const KartuStat({
    super.key,
    required this.judul,
    required this.nilai,
    required this.ikon,
    required this.warna,
    this.catatan,
    this.onTap,
  });

  final String judul;
  final String nilai;
  final IconData ikon;
  final Color warna;
  final String? catatan;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.kartu,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppTheme.bayangan,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: warna.withAlpha(30),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: Icon(ikon, size: 18, color: warna),
                ),
                const Spacer(),
                Text(
                  nilai,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: warna,
                    height: 1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              judul,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.teks,
                height: 1.2,
              ),
            ),
            if (catatan != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  catatan!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppTheme.teksLembut,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Grid kartu angka yang menyesuaikan lebar layar.
class GridStat extends StatelessWidget {
  const GridStat({super.key, required this.kartu});

  final List<Widget> kartu;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        var kolom = c.maxWidth ~/ 190;
        if (kolom < 2) kolom = 2;
        if (kolom > 6) kolom = 6;
        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: kolom,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: kartu,
        );
      },
    );
  }
}

// ============================================================
// PANEL BERJUDUL
// ============================================================
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.judul,
    required this.anak,
    this.catatan,
    this.aksi,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 16),
  });

  final String judul;
  final String? catatan;
  final Widget anak;
  final Widget? aksi;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.kartu,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.bayangan,
      ),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      judul.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: AppTheme.primer,
                      ),
                    ),
                    if (catatan != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          catatan!,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.teksLembut,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              ?aksi,
            ],
          ),
          const SizedBox(height: 12),
          anak,
        ],
      ),
    );
  }
}

// ============================================================
// BARIS FILTER (OPD + status + verifikasi)
// ============================================================
class FilterMonitor extends ConsumerWidget {
  const FilterMonitor({
    super.key,
    this.pakaiDropdownOpd = true,
    this.pakaiToggleVerifikasi = true,
  });

  final bool pakaiDropdownOpd;
  final bool pakaiToggleVerifikasi;

  /// Chip penyaring mengikuti label status resmi. Dasbor OPD tidak memuat
  /// "Ditolak" karena penolakan sepenuhnya kewenangan Dinas Kominfo.
  List<(String?, String)> _daftarStatus() => [
        (null, 'Semua status'),
        for (final s in (pakaiDropdownOpd
            ? AppTheme.statusKominfo
            : AppTheme.statusOpd))
          (s, AppTheme.labelStatus(s)),
      ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opdList = ref.watch(opdListProvider).valueOrNull ?? const [];
    final opdDipilih = ref.watch(opdTerpilihProvider);
    final status = ref.watch(statusTerpilihProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (pakaiDropdownOpd && opdList.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DropdownButtonFormField<String?>(
              key: ValueKey('opd-$opdDipilih'),
              initialValue: opdDipilih,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Organisasi Perangkat Daerah',
                prefixIcon: Icon(Icons.apartment_outlined),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Semua OPD'),
                ),
                for (final o in opdList)
                  DropdownMenuItem<String?>(
                    value: o.id,
                    child: Text(o.nama, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) =>
                  ref.read(opdTerpilihProvider.notifier).state = v,
            ),
          ),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final (nilai, label) in _daftarStatus()) ...[
                ChoiceChip(
                  label: Text(label),
                  selected: status == nilai,
                  onSelected: (_) =>
                      ref.read(statusTerpilihProvider.notifier).state = nilai,
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// BADGE
// ============================================================
class BadgeVerifikasi extends StatelessWidget {
  const BadgeVerifikasi({super.key, required this.terverifikasi});

  final bool terverifikasi;

  @override
  Widget build(BuildContext context) {
    final warna = terverifikasi ? AppTheme.hijau : AppTheme.emasTua;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: warna.withAlpha(28),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            terverifikasi ? Icons.verified : Icons.hourglass_top,
            size: 12,
            color: warna,
          ),
          const SizedBox(width: 4),
          Text(
            terverifikasi ? 'Terverifikasi' : 'Belum diverifikasi',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: warna,
            ),
          ),
        ],
      ),
    );
  }
}

class BadgeKecil extends StatelessWidget {
  const BadgeKecil({
    super.key,
    required this.teks,
    required this.warna,
    this.padat = false,
  });

  final String teks;
  final Color warna;
  final bool padat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: padat ? warna : warna.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        teks,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: padat ? Colors.white : warna,
        ),
      ),
    );
  }
}

// ============================================================
// BARIS LAPORAN UNTUK DASHBOARD
// ============================================================
class BarisLaporanMonitor extends ConsumerWidget {
  const BarisLaporanMonitor({
    super.key,
    required this.laporan,
    this.fotoUrl,
    this.onTap,
    this.tampilkanOpd = true,
  });

  final Laporan laporan;
  final String? fotoUrl;
  final VoidCallback? onTap;
  final bool tampilkanOpd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kategori = ref.watch(kategoriDariIdProvider(laporan.kategoriId));
    final opdList = ref.watch(opdListProvider).valueOrNull ?? const [];
    final opd = opdList.where((o) => o.id == laporan.opdId);
    final namaOpd = laporan.opdId == null
        ? 'Menunggu disposisi Dinas Kominfo'
        : (opd.isEmpty ? '-' : (opd.first.singkatan ?? opd.first.nama));

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: AppTheme.kartu,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.garis),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 64,
                height: 64,
                child: fotoUrl == null
                    ? Container(
                        color: AppTheme.primerMuda,
                        child: const Icon(
                          Icons.photo_outlined,
                          color: AppTheme.primer,
                          size: 20,
                        ),
                      )
                    : Image.network(
                        fotoUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: AppTheme.primerMuda,
                          child: const Icon(
                            Icons.broken_image_outlined,
                            color: AppTheme.primer,
                            size: 20,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      BadgeKecil(
                        teks: AppTheme.labelStatus(laporan.status),
                        warna: AppTheme.warnaStatus(laporan.status),
                      ),
                      if (laporan.prioritas != 'umum')
                        BadgeKecil(
                          teks: laporan.labelPrioritas.toUpperCase(),
                          warna: AppTheme.warnaPrioritas(laporan.prioritas),
                          padat: true,
                        ),
                      BadgeVerifikasi(terverifikasi: laporan.approvedKominfo),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    laporan.judul,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                      color: AppTheme.teks,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      laporan.nomorTiket ?? '-',
                      if (kategori != null) kategori.nama,
                      if (tampilkanOpd) namaOpd,
                      waktuLalu(laporan.createdAt),
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.teksLembut,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AppTheme.teksLembut,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
class PesanKosongMonitor extends StatelessWidget {
  const PesanKosongMonitor({
    super.key,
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
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppTheme.primerMuda,
                borderRadius: BorderRadius.circular(22),
              ),
              alignment: Alignment.center,
              child: Icon(ikon, size: 34, color: AppTheme.primer),
            ),
            const SizedBox(height: 14),
            Text(
              judul,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.teks,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              catatan,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.teksLembut,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
