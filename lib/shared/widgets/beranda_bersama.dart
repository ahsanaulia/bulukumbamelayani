// lib/shared/widgets/beranda_bersama.dart
//
// Komponen beranda yang dipakai bersama oleh aplikasi MASYARAKAT dan PEGAWAI:
// header melengkung + kartu identitas, kartu Pesan Bupati, dan kartu
// Informasi/Pengumuman. Keduanya kini TEKS SAJA (tanpa foto/gambar) sesuai
// permintaan agar ringkas dan cepat dibaca di HP.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/format.dart';
import '../../features/informasi/data/informasi_model.dart';
import '../../features/informasi/presentation/pages/informasi_pages.dart';
import '../../features/informasi/presentation/providers/informasi_providers.dart';
import '../../features/master/presentation/providers/master_providers.dart';
import '../../features/ucapan/data/ucapan_model.dart';
import '../../features/ucapan/presentation/pages/ucapan_detail_page.dart';
import '../../features/ucapan/presentation/providers/ucapan_providers.dart';
import '../theme/app_theme.dart';
import 'logo_daerah.dart';

// ============================================================
// HEADER MELENGKUNG + KARTU IDENTITAS MENGAMBANG
// ============================================================
class HeaderBeranda extends ConsumerWidget {
  const HeaderBeranda({
    super.key,
    required this.onKeluar,
    this.kartu,
    this.aksiKiri,
  });

  final Future<void> Function() onKeluar;

  /// Kartu putih yang menumpang di bawah header (identitas warga/pegawai).
  final Widget? kartu;

  /// Tombol tambahan di kiri baris atas (mis. lonceng notifikasi).
  final Widget? aksiKiri;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daerah = ref.watch(daerahProvider).valueOrNull;

    final atas = MediaQuery.paddingOf(context).top;
    // 60 px terbawah sengaja dikosongkan sebagai ruang tumpang tindih kartu
    // identitas, agar nama aplikasi tidak tertutup.
    final tinggiLatar = atas + 394;

    return SizedBox(
      height: tinggiLatar + (kartu == null ? 0 : 58),
      child: Stack(
        children: [
          Container(
            height: tinggiLatar,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.primerTua, AppTheme.primer],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(36),
              ),
            ),
            padding: EdgeInsets.only(top: atas, bottom: 60),
            child: Column(
              children: [
                SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      const SizedBox(width: 6),
                      ?aksiKiri,
                      const Spacer(),
                      IconButton(
                        tooltip: 'Keluar',
                        onPressed: onKeluar,
                        icon: const Icon(Icons.logout, color: Colors.white),
                      ),
                      const SizedBox(width: 4),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      LogoDaerah(url: daerah?.logoUrl, tinggi: 111),
                      const SizedBox(height: 14),
                      Text(
                        daerah?.namaAplikasi ?? AppConstants.appName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        daerah?.namaKabupaten ?? 'Kabupaten Bulukumba',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xCCFFFFFF),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (kartu != null)
            Positioned(left: 16, right: 16, bottom: 0, child: kartu!),
        ],
      ),
    );
  }
}

/// Kartu identitas mengambang — dipakai warga (NIK/alamat/pekerjaan) maupun
/// pegawai (NIP/OPD/jabatan).
class KartuIdentitasBeranda extends StatelessWidget {
  const KartuIdentitasBeranda({
    super.key,
    required this.nama,
    required this.inisial,
    this.avatarUrl,
    this.baris1,
    this.baris2,
    this.chip,
    this.warnaChip,
  });

  final String nama;
  final String inisial;
  final String? avatarUrl;
  final String? baris1;
  final String? baris2;
  final String? chip;
  final Color? warnaChip;

  @override
  Widget build(BuildContext context) {
    final warna = warnaChip ?? AppTheme.primer;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.kartu,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.bayangan,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              color: warna.withAlpha(28),
              shape: BoxShape.circle,
            ),
            child: CircleAvatar(
              radius: 31,
              backgroundColor: warna.withAlpha(28),
              backgroundImage:
                  avatarUrl == null ? null : NetworkImage(avatarUrl!),
              child: avatarUrl != null
                  ? null
                  : Text(
                      inisial,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: warna,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.teks,
                    height: 1.15,
                  ),
                ),
                if (baris1 != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    baris1!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.teksLembut,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
                if (baris2 != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    baris2!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.teksLembut,
                      height: 1.25,
                    ),
                  ),
                ],
                if (chip != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: warna.withAlpha(26),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      chip!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: warna,
                        fontWeight: FontWeight.w600,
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
}

// ============================================================
// PESAN DARI BUPATI — TEKS SAJA
// ============================================================
class SeksiUcapanBupati extends ConsumerWidget {
  const SeksiUcapanBupati({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daerah = ref.watch(daerahProvider).valueOrNull;
    final async = ref.watch(ucapanSayaProvider);
    final ucapan = ref.watch(ucapanTerbaruProvider);
    final belumDibaca = ref.watch(jumlahUcapanBelumDibacaProvider);
    final sapaan = daerah?.sapaanBupati ?? 'Bupati';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LabelSeksi(
          teks: 'Pesan dari $sapaan',
          aksi: 'Semua',
          onAksi: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const DaftarUcapanPage()),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            decoration: BoxDecoration(
              gradient: AppTheme.gradasiHijau,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.hijau.withAlpha(46)),
              boxShadow: AppTheme.bayangan,
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: async.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: LinearProgressIndicator(minHeight: 3),
                    ),
                    error: (e, _) => const Text(
                      'Pesan tidak dapat dimuat saat ini.',
                      style: TextStyle(color: AppTheme.teksLembut),
                    ),
                    data: (_) => ucapan == null
                        ? Text(
                            'Belum ada pesan dari $sapaan untuk Anda.',
                            style: const TextStyle(
                              color: AppTheme.teksLembut,
                              fontSize: 13.5,
                            ),
                          )
                        : _IsiUcapan(
                            ucapan: ucapan,
                            namaBupati: daerah?.namaBupati ?? 'Bupati',
                            belumDibaca: belumDibaca,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _IsiUcapan extends StatelessWidget {
  const _IsiUcapan({
    required this.ucapan,
    required this.namaBupati,
    required this.belumDibaca,
  });

  final UcapanSaya ucapan;
  final String namaBupati;
  final int belumDibaca;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => UcapanDetailPage(ucapan: ucapan),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: AppTheme.hijau,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.campaign,
                    size: 18, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  namaBupati,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.teks,
                  ),
                ),
              ),
              if (belumDibaca > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.hijau.withAlpha(70)),
                  ),
                  child: Text(
                    '$belumDibaca baru',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppTheme.hijau,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '${ucapan.labelTipe} · ${waktuLalu(ucapan.waktu)}',
            style: const TextStyle(
              fontSize: 11.5,
              color: AppTheme.teksLembut,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            ucapan.judul,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.teks,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            ucapan.cuplikan,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: AppTheme.teksLembut,
            ),
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              Text(
                'Baca selengkapnya',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.hijau,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Icon(Icons.arrow_right_alt, size: 18, color: AppTheme.hijau),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// INFORMASI & PENGUMUMAN — TEKS SAJA
// ============================================================
class SeksiInformasi extends ConsumerWidget {
  const SeksiInformasi({super.key, this.maksimal = 4});

  final int maksimal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(informasiBerandaProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LabelSeksi(
          teks: 'Informasi & Pengumuman',
          aksi: 'Lihat semua',
          onAksi: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const DaftarInformasiPage()),
          ),
        ),
        const SizedBox(height: 10),
        async.when(
          loading: () => const SizedBox(
            height: 90,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) =>
              const PesanKosongBeranda('Informasi tidak dapat dimuat saat ini.'),
          data: (list) {
            if (list.isEmpty) {
              return const PesanKosongBeranda(
                'Belum ada informasi yang dipublikasikan.',
              );
            }
            final tampil = list.take(maksimal).toList();
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  gradient: AppTheme.gradasiUngu,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.ungu.withAlpha(40)),
                  boxShadow: AppTheme.bayangan,
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 13, 14, 3),
                      child: Row(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(
                              color: AppTheme.ungu,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: const Icon(Icons.announcement_outlined,
                                size: 16, color: Colors.white),
                          ),
                          const SizedBox(width: 9),
                          const Text(
                            'Kabar terbaru untuk warga',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.ungu,
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (var i = 0; i < tampil.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          indent: 14,
                          color: AppTheme.ungu.withAlpha(30),
                        )
                      else
                        const SizedBox(height: 6),
                      _BarisInformasi(informasi: tampil[i]),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _BarisInformasi extends StatelessWidget {
  const _BarisInformasi({required this.informasi});

  final Informasi informasi;

  @override
  Widget build(BuildContext context) {
    final i = informasi;
    final warna = i.pembangunan ? AppTheme.emasTua : AppTheme.primerTerang;

    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => InformasiDetailPage(informasi: i),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 4,
              height: 40,
              margin: const EdgeInsets.only(top: 2, right: 11),
              decoration: BoxDecoration(
                color: warna,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (i.isPinned) ...[
                        const Icon(Icons.push_pin,
                            size: 12, color: AppTheme.emasTua),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        i.labelJenis.toUpperCase(),
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: warna,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    i.judul,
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
                    '${i.sumber} · ${tanggalIndo(i.publishedAt)}',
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
            const Icon(Icons.chevron_right,
                size: 20, color: AppTheme.teksLembut),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// KOMPONEN KECIL
// ============================================================
class LabelSeksi extends StatelessWidget {
  const LabelSeksi({
    super.key,
    required this.teks,
    this.catatan,
    this.aksi,
    this.onAksi,
  });

  final String teks;
  final String? catatan;
  final String? aksi;
  final VoidCallback? onAksi;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  teks.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: AppTheme.primer,
                  ),
                ),
                if (catatan != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      catatan!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.teksLembut,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (aksi != null)
            TextButton(
              onPressed: onAksi,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(aksi!, style: const TextStyle(fontSize: 12.5)),
            ),
        ],
      ),
    );
  }
}

class PesanKosongBeranda extends StatelessWidget {
  const PesanKosongBeranda(this.teks, {super.key});

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
        decoration: BoxDecoration(
          color: AppTheme.kartu,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.garis),
        ),
        child: Text(
          teks,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppTheme.teksLembut, fontSize: 13),
        ),
      ),
    );
  }
}
