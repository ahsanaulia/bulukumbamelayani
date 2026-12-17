// lib/features/pegawai/presentation/pages/detail_tugas_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/utils/format.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../chat/presentation/widgets/tombol_hubungi_laporan.dart';
import '../../../laporan/presentation/pages/daftar_aduan_page.dart'
    show BadgeStatus;
import '../providers/tugas_providers.dart';
import 'form_penyelesaian_page.dart';

Future<void> bukaDetailTugas(BuildContext context, String laporanId) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DetailTugasPage(laporanId: laporanId),
      ),
    );

class DetailTugasPage extends ConsumerWidget {
  const DetailTugasPage({super.key, required this.laporanId});

  final String laporanId;

  Future<void> _bukaPeta(double lat, double lng) async {
    final uri =
        Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(tugasProvider(laporanId));
    final foto = ref.watch(fotoTugasProvider(laporanId)).valueOrNull ?? const [];
    final detil = ref.watch(detilLaporanProvider(laporanId)).valueOrNull;
    final pelapor = ref.watch(pelaporTugasProvider(laporanId)).valueOrNull;
    final tim = ref.watch(timTugasProvider(laporanId)).valueOrNull ?? const [];
    final sudahDiterima = ref.watch(sudahDiterimaProvider(laporanId));
    final sibuk = ref.watch(aksiTugasProvider).isLoading;

    if (l == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final kategori = detil?['kategori'];
    final warnaKategori = AppTheme.dariHex(
      kategori is Map ? kategori['warna'] as String? : null,
      AppTheme.primer,
    );
    final bisaSelesaikan = l.dikerjakan && sudahDiterima;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppTheme.teks,
        title: Text(
          l.nomorTiket ?? 'Detail Tugas',
          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.latarLembut),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
            children: [
              Wrap(
                spacing: 7,
                runSpacing: 6,
                children: [
                  BadgeStatus(status: l.status),
                  if (l.isAnonim)
                    const _Lencana(
                      teks: 'PELAPOR ANONIM',
                      warna: AppTheme.ungu,
                    ),
                  if (l.diselesaikanDiKantor)
                    const _Lencana(
                      teks: 'DISELESAIKAN DI KANTOR',
                      warna: AppTheme.primerTerang,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                l.judul,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  height: 1.25,
                  color: AppTheme.teks,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${kategori is Map ? kategori['nama'] : 'Aduan'} · '
                'masuk ${waktuLalu(l.createdAt)}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.teksLembut,
                ),
              ),
              const SizedBox(height: 16),

              if (foto.isNotEmpty) ...[
                SizedBox(
                  height: 172,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: foto.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, i) => ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.network(
                        foto[i].url,
                        width: 230,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 230,
                          color: AppTheme.primerMuda,
                          child: const Icon(Icons.broken_image_outlined),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              _Kartu(
                judul: 'Uraian aduan',
                ikon: Icons.notes_outlined,
                warna: warnaKategori,
                anak: Text(
                  l.deskripsi,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.55,
                    color: AppTheme.teks,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              _Kartu(
                judul: 'Lokasi kejadian',
                ikon: Icons.place_outlined,
                warna: AppTheme.merah,
                anak: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (l.alamatLokasi != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          l.alamatLokasi!,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppTheme.teks,
                            height: 1.45,
                          ),
                        ),
                      ),
                    Text(
                      l.koordinat,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.teksLembut,
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => _bukaPeta(l.latitude, l.longitude),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: const Text('Buka di peta / navigasi'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ---------------- IDENTITAS PELAPOR ----------------
              _Kartu(
                judul: 'Identitas pelapor',
                ikon: l.isAnonim
                    ? Icons.shield_outlined
                    : Icons.person_outline,
                warna: l.isAnonim ? AppTheme.teksLembut : AppTheme.primer,
                anak: l.isAnonim || pelapor == null
                    ? const Text(
                        'Warga memilih menyembunyikan identitasnya. Bila Anda '
                        'perlu menghubungi pelapor, sampaikan permintaan '
                        'kepada admin OPD Anda.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.5,
                          color: AppTheme.teksLembut,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${pelapor['nama_lengkap']}',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.teks,
                            ),
                          ),
                          if ((pelapor['no_hp'] as String?) != null) ...[
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () => launchUrl(
                                Uri.parse('tel:${pelapor['no_hp']}'),
                              ),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(42),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: const Icon(Icons.phone_outlined, size: 17),
                              label: Text('${pelapor['no_hp']}'),
                            ),
                          ],
                        ],
                      ),
              ),
              const SizedBox(height: 12),

              TombolHubungiLaporan(
                laporanId: laporanId,
                jenis: 'petugas_warga',
                label: 'Chat dengan pelapor',
                judul: (pelapor?['nama_lengkap'] as String?) ?? 'Pelapor',
                keterangan: l.nomorTiket,
              ),
              const SizedBox(height: 12),

              // ---------------- TIM ----------------
              if (tim.length > 1) ...[
                _Kartu(
                  judul: 'Tim penanganan',
                  ikon: Icons.groups_outlined,
                  warna: AppTheme.hijau,
                  anak: Column(
                    children: [
                      for (final t in tim)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Row(
                            children: [
                              Icon(
                                t['peran'] == 'ketua'
                                    ? Icons.star_rounded
                                    : Icons.person_outline,
                                size: 17,
                                color: t['peran'] == 'ketua'
                                    ? AppTheme.emas
                                    : AppTheme.teksLembut,
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  t['petugas'] is Map
                                      ? '${(t['petugas'] as Map)['nama_lengkap']}'
                                      : 'Pegawai',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                              if (t['peran'] == 'ketua')
                                const Text(
                                  'ketua',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.emasTua,
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              if (l.ditangguhkan) ...[
                _Kartu(
                  judul: 'Ditangguhkan',
                  ikon: Icons.pause_circle_outline,
                  warna: AppTheme.emasTua,
                  anak: Text(
                    l.alasanPenangguhan ??
                        'Admin OPD menangguhkan penanganan aduan ini.',
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: AppTheme.teks,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              _Kartu(
                judul: 'Batas waktu penyelesaian',
                ikon: Icons.schedule,
                warna: AppTheme.emasTua,
                anak: Text(
                  l.batasSlaAt == null
                      ? '-'
                      : '${tanggalJamIndo(l.batasSlaAt)}  ·  '
                          '${l.selesai ? (l.isTepatWaktu == true ? "selesai tepat waktu" : "selesai melewati batas") : sisaWaktu(l.batasSlaAt!)}',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: l.selesai
                        ? (l.isTepatWaktu == true
                            ? AppTheme.hijau
                            : AppTheme.merah)
                        : (DateTime.now().isAfter(l.batasSlaAt ??
                                DateTime.now().add(const Duration(days: 1)))
                            ? AppTheme.merah
                            : AppTheme.teks),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: l.tertutup
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: !sudahDiterima
                    ? FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          backgroundColor: AppTheme.primer,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: sibuk
                            ? null
                            : () async {
                                final ok = await ref
                                    .read(aksiTugasProvider.notifier)
                                    .terima(l.id);
                                if (!context.mounted) return;
                                final e = ref.read(aksiTugasProvider).error;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(ok
                                        ? 'Tugas diterima. Silakan kerjakan di lapangan.'
                                        : (e == null
                                            ? 'Gagal menerima tugas.'
                                            : pesanTugasError(e))),
                                    backgroundColor:
                                        ok ? AppTheme.hijau : AppTheme.merah,
                                  ),
                                );
                              },
                        icon: const Icon(Icons.how_to_reg),
                        label: const Text('Terima tugas'),
                      )
                    : FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          backgroundColor: AppTheme.hijau,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: bisaSelesaikan
                            ? () => bukaFormPenyelesaian(context, l)
                            : null,
                        icon: const Icon(Icons.task_alt),
                        label: Text(
                          l.ditangguhkan
                              ? 'Ditangguhkan admin OPD'
                              : 'Kirim penyelesaian',
                        ),
                      ),
              ),
            ),
    );
  }
}

// ============================================================
class _Kartu extends StatelessWidget {
  const _Kartu({
    required this.judul,
    required this.ikon,
    required this.warna,
    required this.anak,
  });

  final String judul;
  final IconData ikon;
  final Color warna;
  final Widget anak;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
        boxShadow: AppTheme.bayanganHalus,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: warna.withAlpha(28),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(ikon, size: 17, color: warna),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  judul,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.teks,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          anak,
        ],
      ),
    );
  }
}

class _Lencana extends StatelessWidget {
  const _Lencana({required this.teks, required this.warna});
  final String teks;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: warna.withAlpha(26),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        teks,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: warna,
        ),
      ),
    );
  }
}
