// lib/features/laporan/presentation/pages/detail_aduan_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../chat/presentation/widgets/tombol_hubungi_laporan.dart';
import '../../../master/presentation/providers/master_providers.dart';
import '../../data/laporan_models.dart';
import '../providers/laporan_providers.dart';
import 'daftar_aduan_page.dart' show BadgeStatus, BadgePrioritas;
import 'daftar_penyelesaian_page.dart' show KartuPenyelesaian;

class DetailAduanPage extends ConsumerWidget {
  const DetailAduanPage({super.key, required this.laporanId});

  final String laporanId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final laporan = ref.watch(laporanProvider(laporanId));

    if (laporan == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Aduan')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final foto = ref.watch(fotoLaporanProvider(laporanId)).valueOrNull ?? const [];
    final riwayat =
        ref.watch(riwayatLaporanProvider(laporanId)).valueOrNull ?? const [];
    final penyelesaian = ref.watch(penyelesaianLaporanProvider(laporanId));

    final kategori = ref.watch(kategoriDariIdProvider(laporan.kategoriId));
    final opdList = ref.watch(opdListProvider).valueOrNull ?? const [];
    final opd = opdList.where((o) => o.id == laporan.opdId);
    final namaOpd = laporan.opdId == null
        ? 'Menunggu disposisi Dinas Kominfo'
        : (opd.isEmpty ? '-' : (opd.first.singkatan ?? opd.first.nama));

    return Scaffold(
      appBar: AppBar(title: Text(laporan.nomorTiket ?? 'Detail Aduan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Row(
            children: [
              BadgeStatus(status: laporan.status),
              const SizedBox(width: 6),
              BadgePrioritas(prioritas: laporan.prioritas),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            laporan.judul,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              height: 1.3,
              color: AppTheme.teks,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${kategori?.nama ?? 'Aduan'} · $namaOpd',
            style: const TextStyle(fontSize: 12.5, color: AppTheme.teksLembut),
          ),
          const SizedBox(height: 4),
          Text(
            'Dikirim ${tanggalJamIndo(laporan.createdAt)}',
            style: const TextStyle(fontSize: 12, color: AppTheme.teksLembut),
          ),

          if (laporan.ditolak && laporan.alasanPenolakan != null) ...[
            const SizedBox(height: 14),
            _Kotak(
              warna: AppTheme.merah,
              ikon: Icons.block,
              judul: 'Aduan ditolak',
              isi: laporan.alasanPenolakan!,
            ),
          ],

          // Alasan penangguhan dari OPD — supaya warga tahu mengapa aduannya
          // belum dikerjakan, bukan sekadar melihat status berubah.
          if (laporan.ditangguhkan) ...[
            const SizedBox(height: 14),
            _Kotak(
              warna: AppTheme.emasTua,
              ikon: Icons.pause_circle_outline,
              judul: 'Penanganan ditangguhkan sementara',
              isi: laporan.alasanPenangguhan ??
                  'Instansi terkait menangguhkan penanganan aduan ini.',
            ),
          ],

          if (laporan.diselesaikanDiKantor && !laporan.selesai) ...[
            const SizedBox(height: 14),
            _Kotak(
              warna: AppTheme.primerTerang,
              ikon: Icons.apartment_outlined,
              judul: 'Ditangani di kantor',
              isi: 'Aduan ini ditangani langsung oleh instansi terkait tanpa '
                  'pemeriksaan lapangan.',
            ),
          ],

          if (!laporan.tertutup &&
              (laporan.opdId != null || laporan.jumlahPetugas > 0)) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                if (laporan.opdId != null)
                  TombolHubungiLaporan(
                    laporanId: laporan.id,
                    jenis: 'opd_warga',
                    label: 'Hubungi OPD',
                    judul: namaOpd,
                    keterangan: laporan.nomorTiket,
                    icon: Icons.apartment_outlined,
                  ),
                if (laporan.jumlahPetugas > 0)
                  TombolHubungiLaporan(
                    laporanId: laporan.id,
                    jenis: 'petugas_warga',
                    label: 'Hubungi Petugas',
                    judul: 'Petugas lapangan',
                    keterangan: laporan.nomorTiket,
                    icon: Icons.engineering_outlined,
                  ),
              ],
            ),
          ],

          const SizedBox(height: 18),
          const _JudulBagian('Uraian'),
          Text(
            laporan.deskripsi,
            style: const TextStyle(fontSize: 14.5, height: 1.6),
          ),

          if (foto.isNotEmpty) ...[
            const SizedBox(height: 20),
            const _JudulBagian('Foto laporan'),
            SizedBox(
              height: 150,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: foto.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, i) => GestureDetector(
                  onTap: () => _lihatFoto(context, foto[i].url),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      foto[i].url,
                      width: 190,
                      height: 150,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 190,
                        color: AppTheme.primerMuda,
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 20),
          const _JudulBagian('Lokasi kejadian'),
          _KartuKoordinat(
            alamat: laporan.alamatLokasi,
            koordinat: laporan.koordinat,
            akurasi: laporan.akurasiMeter,
          ),

          if (laporan.batasSlaAt != null && !laporan.selesai) ...[
            const SizedBox(height: 14),
            _Kotak(
              warna: AppTheme.peringatan,
              ikon: Icons.schedule,
              judul: 'Target penyelesaian',
              isi: tanggalJamIndo(laporan.batasSlaAt),
            ),
          ],

          if (laporan.selesai) ...[
            const SizedBox(height: 14),
            _Kotak(
              warna: AppTheme.hijau,
              ikon: Icons.check_circle_outline,
              judul: laporan.isTepatWaktu == true
                  ? 'Selesai tepat waktu'
                  : 'Selesai',
              isi: 'Diselesaikan ${tanggalJamIndo(laporan.selesaiAt)}'
                  '${laporan.durasiTotalMenit == null ? '' : ' · lama penanganan ${durasiMenit(laporan.durasiTotalMenit)}'}',
            ),
          ],

          if (penyelesaian.isNotEmpty) ...[
            const SizedBox(height: 20),
            const _JudulBagian('Penyelesaian oleh petugas'),
            for (final p in penyelesaian)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: KartuPenyelesaian(penyelesaian: p, ringkas: true),
              ),
          ],

          if (riwayat.isNotEmpty) ...[
            const SizedBox(height: 20),
            const _JudulBagian('Riwayat status'),
            _Linimasa(riwayat: riwayat),
          ],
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

// ============================================================
class _JudulBagian extends StatelessWidget {
  const _JudulBagian(this.teks);
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        teks.toUpperCase(),
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: AppTheme.primer,
        ),
      ),
    );
  }
}

class _KartuKoordinat extends StatelessWidget {
  const _KartuKoordinat({
    required this.koordinat,
    this.alamat,
    this.akurasi,
  });

  final String koordinat;
  final String? alamat;
  final double? akurasi;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.kartu,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.garis),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.primerMuda,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.place, color: AppTheme.primer, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alamat ?? 'Titik lokasi',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.teks,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  akurasi == null
                      ? koordinat
                      : '$koordinat · ±${akurasi!.round()} m',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.teksLembut,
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

class _Kotak extends StatelessWidget {
  const _Kotak({
    required this.warna,
    required this.ikon,
    required this.judul,
    required this.isi,
  });

  final Color warna;
  final IconData ikon;
  final String judul;
  final String isi;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: warna.withAlpha(20),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: warna.withAlpha(60)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, color: warna, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: warna,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isi,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.teks,
                    height: 1.4,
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

class _Linimasa extends StatelessWidget {
  const _Linimasa({required this.riwayat});

  final List<RiwayatLaporan> riwayat;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < riwayat.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 13,
                      height: 13,
                      margin: const EdgeInsets.only(top: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.warnaStatus(riwayat[i].statusBaru),
                        shape: BoxShape.circle,
                      ),
                    ),
                    if (i != riwayat.length - 1)
                      Expanded(
                        child: Container(width: 2, color: AppTheme.garis),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppTheme.labelStatus(riwayat[i].statusBaru),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.teks,
                          ),
                        ),
                        Text(
                          tanggalJamIndo(riwayat[i].createdAt),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.teksLembut,
                          ),
                        ),
                        if (riwayat[i].catatan?.isNotEmpty == true)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              riwayat[i].catatan!,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.teks,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
