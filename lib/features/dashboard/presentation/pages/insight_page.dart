// lib/features/dashboard/presentation/pages/insight_page.dart

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/utils/format.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../auth/domain/entities/app_role.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../laporan/data/laporan_models.dart';
import '../providers/monitor_providers.dart';
import '../widgets/monitor_widgets.dart';
import 'control_page.dart' show PanelKontrol;

/// Titik tengah Kabupaten Bulukumba.
const LatLng kPusatBulukumba = LatLng(-5.5500, 120.2000);

class InsightPage extends ConsumerWidget {
  const InsightPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lebar = layarLebar(context);
    final role = ref.watch(roleProvider) ?? AppRole.adminOpd;
    final r = ref.watch(ringkasanProvider);
    final async = ref.watch(laporanMonitorProvider);

    if (async.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: EdgeInsets.all(lebar ? 20 : 14),
      children: [
        FilterMonitor(pakaiDropdownOpd: role.lintasOpd),
        const SizedBox(height: 16),

        // ---------- KARTU ANGKA ----------
        // Catatan: label "Aduan baru" berarti dua hal berbeda —
        // di Kominfo = aduan warga yang belum didisposisikan,
        // di OPD     = aduan yang baru diteruskan Kominfo.
        GridStat(
          kartu: role.lintasOpd
              ? [
                  KartuStat(
                    judul: 'Total aduan',
                    nilai: '${r.total}',
                    ikon: Icons.inbox_outlined,
                    warna: AppTheme.primer,
                    catatan: 'sejak aplikasi berjalan',
                  ),
                  KartuStat(
                    judul: 'Aduan baru',
                    nilai: '${r.aduanBaru}',
                    ikon: Icons.markunread_mailbox_outlined,
                    warna: AppTheme.peringatan,
                    catatan: 'perlu diverifikasi admin Infokom',
                  ),
                  KartuStat(
                    judul: 'Diteruskan ke OPD',
                    nilai: '${r.diteruskan}',
                    ikon: Icons.send_outlined,
                    warna: AppTheme.primerTerang,
                    catatan: 'menunggu tindakan OPD',
                  ),
                  KartuStat(
                    judul: 'Dikerjakan',
                    nilai: '${r.dikerjakan}',
                    ikon: Icons.engineering_outlined,
                    warna: AppTheme.ungu,
                    catatan: 'sedang ditangani OPD',
                  ),
                  KartuStat(
                    judul: 'Ditangguhkan',
                    nilai: '${r.ditangguhkan}',
                    ikon: Icons.pause_circle_outline,
                    warna: AppTheme.emasTua,
                    catatan: 'ditunda oleh OPD',
                  ),
                  KartuStat(
                    judul: 'Selesai',
                    nilai: '${r.selesai}',
                    ikon: Icons.task_alt,
                    warna: AppTheme.hijau,
                    catatan: '${r.persenSelesai.toStringAsFixed(0)}% dari total',
                  ),
                  KartuStat(
                    judul: 'Tepat waktu',
                    nilai: '${r.persenTepatWaktu.toStringAsFixed(0)}%',
                    ikon: Icons.speed,
                    warna: AppTheme.emasTua,
                    catatan: r.rataJamSelesai == 0
                        ? 'belum ada penyelesaian'
                        : 'rata-rata ${r.rataJamSelesai.toStringAsFixed(1)} jam',
                  ),
                ]
              : [
                  KartuStat(
                    judul: 'Total aduan',
                    nilai: '${r.total}',
                    ikon: Icons.inbox_outlined,
                    warna: AppTheme.primer,
                    catatan: 'sejak aplikasi berjalan',
                  ),
                  KartuStat(
                    judul: 'Aduan baru',
                    nilai: '${r.aduanBaruOpd}',
                    ikon: Icons.markunread_mailbox_outlined,
                    warna: AppTheme.peringatan,
                    catatan: 'diteruskan Kominfo, belum ditangani',
                  ),
                  KartuStat(
                    judul: 'Dikerjakan',
                    nilai: '${r.dikerjakan}',
                    ikon: Icons.engineering_outlined,
                    warna: AppTheme.ungu,
                    catatan: 'sudah ditugaskan / di kantor',
                  ),
                  KartuStat(
                    judul: 'Ditangguhkan',
                    nilai: '${r.ditangguhkan}',
                    ikon: Icons.pause_circle_outline,
                    warna: AppTheme.emasTua,
                    catatan: 'ditunda disertai alasan',
                  ),
                  KartuStat(
                    judul: 'Selesai',
                    nilai: '${r.selesai}',
                    ikon: Icons.task_alt,
                    warna: AppTheme.hijau,
                    catatan: '${r.persenSelesai.toStringAsFixed(0)}% dari total',
                  ),
                  KartuStat(
                    judul: 'Tepat waktu',
                    nilai: '${r.persenTepatWaktu.toStringAsFixed(0)}%',
                    ikon: Icons.speed,
                    warna: AppTheme.emasTua,
                    catatan: r.rataJamSelesai == 0
                        ? 'belum ada penyelesaian'
                        : 'rata-rata ${r.rataJamSelesai.toStringAsFixed(1)} jam',
                  ),
                ],
        ),
        const SizedBox(height: 16),

        // ---------- GRAFIK ----------
        if (lebar)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: const [
                Expanded(flex: 4, child: _PanelStatus()),
                SizedBox(width: 16),
                Expanded(flex: 6, child: _PanelPerOpd()),
              ],
            ),
          )
        else ...[
          const _PanelStatus(),
          const SizedBox(height: 16),
          const _PanelPerOpd(),
        ],
        const SizedBox(height: 16),

        // ---------- PETA ----------
        _PanelPeta(tinggi: lebar ? 420 : 260),
        const SizedBox(height: 16),

        // ---------- FOTO & OPD TERCEPAT ----------
        if (lebar)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: const [
                Expanded(flex: 6, child: _PanelFotoTerbaru()),
                SizedBox(width: 16),
                Expanded(flex: 4, child: _PanelOpdTercepat()),
              ],
            ),
          )
        else ...[
          const _PanelFotoTerbaru(),
          const SizedBox(height: 16),
          const _PanelOpdTercepat(),
        ],
        const SizedBox(height: 16),
        const _PanelSebaranJenis(),
        const SizedBox(height: 24),
      ],
    );
  }
}

// ============================================================
// DONAT STATUS
// ============================================================
class _PanelStatus extends ConsumerWidget {
  const _PanelStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(ringkasanProvider);

    final lintasOpd = (ref.watch(roleProvider) ?? AppRole.adminOpd).lintasOpd;

    final bagian = <(String, int, Color)>[
      if (lintasOpd) ('Aduan baru', r.aduanBaru, AppTheme.peringatan),
      (
        lintasOpd ? 'Diteruskan ke OPD' : 'Aduan baru',
        r.diteruskan,
        AppTheme.primerTerang
      ),
      ('Dikerjakan', r.dikerjakan, AppTheme.ungu),
      ('Ditangguhkan', r.ditangguhkan, AppTheme.emasTua),
      ('Selesai', r.selesai, AppTheme.hijau),
      if (lintasOpd) ('Ditolak', r.ditolak, AppTheme.merah),
    ].where((e) => e.$2 > 0).toList();

    return Panel(
      judul: 'Komposisi status aduan',
      catatan: 'Total ${r.total} aduan',
      anak: bagian.isEmpty
          ? const _Kosong('Belum ada aduan untuk ditampilkan.')
          : Column(
              children: [
                SizedBox(
                  height: 190,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 48,
                      sections: [
                        for (final b in bagian)
                          PieChartSectionData(
                            value: b.$2.toDouble(),
                            color: b.$3,
                            radius: 42,
                            title: '${b.$2}',
                            titleStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  children: [
                    for (final b in bagian) _Legenda(warna: b.$3, teks: b.$1),
                  ],
                ),
              ],
            ),
    );
  }
}

// ============================================================
// BATANG PERBANDINGAN ANTAR OPD
// ============================================================
class _PanelPerOpd extends ConsumerWidget {
  const _PanelPerOpd();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stat = ref.watch(statistikOpdProvider).take(8).toList();

    if (stat.isEmpty) {
      return const Panel(
        judul: 'Perbandingan aduan antar OPD',
        anak: _Kosong('Belum ada aduan untuk dibandingkan.'),
      );
    }

    final maks = stat
        .map((s) => s.total)
        .reduce((a, b) => a > b ? a : b)
        .toDouble();

    return Panel(
      judul: 'Perbandingan aduan antar OPD',
      catatan: 'Delapan OPD dengan aduan terbanyak',
      anak: SizedBox(
        height: 240,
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
                  barRods: [
                    BarChartRodData(
                      toY: stat[i].total.toDouble(),
                      width: 18,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(6),
                      ),
                      color:
                          AppTheme.paletMenu[i % AppTheme.paletMenu.length],
                      rodStackItems: [
                        BarChartRodStackItem(
                          0,
                          stat[i].selesai.toDouble(),
                          AppTheme.hijau,
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// PETA SEBARAN ADUAN
// ============================================================
class _PanelPeta extends ConsumerStatefulWidget {
  const _PanelPeta({required this.tinggi});

  final double tinggi;

  @override
  ConsumerState<_PanelPeta> createState() => _PanelPetaState();
}

class _PanelPetaState extends ConsumerState<_PanelPeta> {
  /// Peta dikunci secara bawaan supaya gulungan halaman tidak tertahan
  /// (roda tetikus di atas peta akan diserap peta, bukan diteruskan ke
  /// halaman). Pengguna mengaktifkannya sendiri bila ingin menggeser peta.
  bool _aktif = false;

  @override
  Widget build(BuildContext context) {
    final tinggi = widget.tinggi;
    final list = ref.watch(laporanTersaringProvider);
    final titik = list
        .where((l) => l.latitude != 0 && l.longitude != 0)
        .take(300)
        .toList();

    return Panel(
      judul: 'Peta sebaran aduan',
      catatan: '${titik.length} titik · warna mengikuti status aduan',
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      anak: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: tinggi,
              child: titik.isEmpty
                  ? Container(
                      color: AppTheme.primerMuda,
                      alignment: Alignment.center,
                      child: const Text(
                        'Belum ada titik aduan',
                        style: TextStyle(color: AppTheme.teksLembut),
                      ),
                    )
                  : Stack(
                      children: [
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: FlutterMap(
                      options: MapOptions(
                        initialCenter: kPusatBulukumba,
                        initialZoom: 10.2,
                        minZoom: 8,
                        maxZoom: 18,
                        interactionOptions: InteractionOptions(
                          flags: _aktif
                              ? InteractiveFlag.all & ~InteractiveFlag.rotate
                              : InteractiveFlag.none,
                        ),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'go.id.bulukumbakab.lapor',
                        ),
                        MarkerLayer(
                          markers: [
                            for (final l in titik)
                              Marker(
                                point: LatLng(l.latitude, l.longitude),
                                width: 26,
                                height: 26,
                                // Tooltip (MouseRegion per marker) hanya
                                // dipasang saat peta aktif — saat terkunci
                                // (keadaan awal) ia tidak berguna karena
                                // lapisan penahan di atasnya menyerap semua
                                // sentuhan, tapi tetap mahal dibangun di web
                                // (300 titik × listener hover).
                                child: !_aktif
                                    ? Container(
                                        decoration: BoxDecoration(
                                          color:
                                              AppTheme.warnaStatus(l.status),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 2,
                                          ),
                                        ),
                                      )
                                    : Tooltip(
                                        message: '${l.judul}\n'
                                            '${AppTheme.labelStatus(l.status)}',
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: AppTheme.warnaStatus(
                                                l.status),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                      ),
                              ),
                          ],
                        ),
                      ],
                            ),
                          ),
                        ),
                        // Lapisan penahan: menyerap sentuhan/roda tetikus
                        // selama peta terkunci, agar halaman tetap tergulir.
                        if (!_aktif)
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => setState(() => _aktif = true),
                              child: const SizedBox.expand(),
                            ),
                          ),
                        Positioned(
                          right: 10,
                          top: 10,
                          child: Material(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            elevation: 2,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () => setState(() => _aktif = !_aktif),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 7,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _aktif
                                          ? Icons.lock_open
                                          : Icons.lock_outline,
                                      size: 15,
                                      color: _aktif
                                          ? AppTheme.hijau
                                          : AppTheme.teksLembut,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _aktif
                                          ? 'Kunci peta'
                                          : 'Aktifkan peta',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: _aktif
                                            ? AppTheme.hijau
                                            : AppTheme.teksLembut,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 10),
          const Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              _Legenda(warna: AppTheme.peringatan, teks: 'Menunggu verifikasi'),
              _Legenda(warna: AppTheme.primerTerang, teks: 'Diteruskan'),
              _Legenda(warna: AppTheme.ungu, teks: 'Diproses'),
              _Legenda(warna: AppTheme.hijau, teks: 'Selesai'),
              _Legenda(warna: AppTheme.merah, teks: 'Ditolak'),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// FOTO ADUAN TERBARU
// ============================================================
class _PanelFotoTerbaru extends ConsumerWidget {
  const _PanelFotoTerbaru();

  void _buka(BuildContext context, Laporan l) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(l.nomorTiket ?? 'Detail Aduan')),
          body: PanelKontrol(laporanId: l.id),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foto = ref.watch(fotoTerbaruProvider);

    return Panel(
      judul: 'Foto aduan terbaru',
      catatan: 'Empat aduan paling baru yang berfoto',
      anak: foto.isEmpty
          ? const _Kosong('Belum ada foto aduan.')
          : LayoutBuilder(
              builder: (context, c) {
                final kolom = c.maxWidth > 520 ? 4 : 2;
                return GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: kolom,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.92,
                  children: [
                    for (final (l, url) in foto)
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _buka(context, l),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  url,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    color: AppTheme.primerMuda,
                                    child: const Icon(
                                      Icons.broken_image_outlined,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l.judul,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.teks,
                              ),
                            ),
                            Text(
                              waktuLalu(l.createdAt),
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppTheme.teksLembut,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
    );
  }
}

// ============================================================
// OPD TERCEPAT
// ============================================================
class _PanelOpdTercepat extends ConsumerWidget {
  const _PanelOpdTercepat();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stat = ref.watch(opdTercepatProvider).take(6).toList();

    return Panel(
      judul: 'Reaksi penyelesaian tercepat',
      catatan: 'Rata-rata waktu aduan masuk sampai selesai',
      anak: stat.isEmpty
          ? const _Kosong('Belum ada aduan yang selesai.')
          : Column(
              children: [
                for (var i = 0; i < stat.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: i == 0
                                ? AppTheme.emas
                                : AppTheme.primerMuda,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${i + 1}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: i == 0 ? Colors.white : AppTheme.primer,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                stat[i].nama,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.teks,
                                ),
                              ),
                              Text(
                                '${stat[i].selesai} selesai dari '
                                '${stat[i].total} aduan',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppTheme.teksLembut,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          durasiMenit((stat[i].rataJam * 60).round()),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.hijau,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

// ============================================================
// SEBARAN JENIS LAPORAN
// ============================================================
class _PanelSebaranJenis extends ConsumerWidget {
  const _PanelSebaranJenis();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sebaran = ref.watch(sebaranJenisProvider).take(10).toList();
    if (sebaran.isEmpty) {
      return const Panel(
        judul: 'Sebaran jenis aduan',
        anak: _Kosong('Belum ada aduan.'),
      );
    }

    final maks = sebaran
        .map((e) => e.$2)
        .reduce((a, b) => a > b ? a : b)
        .toDouble();

    return Panel(
      judul: 'Sebaran jenis aduan',
      catatan: 'Sepuluh jenis aduan terbanyak',
      anak: Column(
        children: [
          for (var i = 0; i < sebaran.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 132,
                    child: Text(
                      sebaran[i].$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.teks,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: sebaran[i].$2 / maks,
                        minHeight: 12,
                        backgroundColor: AppTheme.latar,
                        color: AppTheme
                            .paletMenu[i % AppTheme.paletMenu.length],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 28,
                    child: Text(
                      '${sebaran[i].$2}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.teks,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
class _Legenda extends StatelessWidget {
  const _Legenda({required this.warna, required this.teks});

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

class _Kosong extends StatelessWidget {
  const _Kosong(this.teks);
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 26),
      child: Center(
        child: Text(
          teks,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppTheme.teksLembut, fontSize: 12.5),
        ),
      ),
    );
  }
}
