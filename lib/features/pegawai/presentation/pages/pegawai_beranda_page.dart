// lib/features/pegawai/presentation/pages/pegawai_beranda_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/beranda_bersama.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../informasi/presentation/providers/informasi_providers.dart';
import '../../../laporan/data/laporan_models.dart';
import '../../../notifikasi/presentation/widgets/pemantau_notifikasi.dart';
import '../../../ucapan/presentation/providers/ucapan_providers.dart';
import '../providers/tugas_providers.dart';
import 'daftar_tugas_page.dart';

/// Beranda pegawai — tata letaknya sama persis dengan beranda masyarakat,
/// hanya menunya yang berbeda (tugas, bukan menu aduan).
class PegawaiBerandaPage extends ConsumerWidget {
  const PegawaiBerandaPage({
    super.key,
    required this.onKeluar,
    required this.onPindahTab,
  });

  final Future<void> Function() onKeluar;
  final void Function(int) onPindahTab;

  Future<void> _muatUlang(WidgetRef ref) async {
    ref.invalidate(ucapanSayaProvider);
    ref.invalidate(informasiBerandaProvider);
    ref.invalidate(penyelesaianPegawaiProvider);
    await ref.read(profilProvider.notifier).muatUlang();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profil = ref.watch(profilProvider).valueOrNull;

    return RefreshIndicator(
      onRefresh: () => _muatUlang(ref),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          HeaderBeranda(
            onKeluar: onKeluar,
            aksiKiri: const TombolNotifikasi(),
            kartu: profil == null
                ? null
                : KartuIdentitasBeranda(
                    nama: profil.namaLengkap,
                    inisial: profil.inisial,
                    avatarUrl: profil.avatarUrl,
                    baris1: profil.nip != null
                        ? 'NIP ${profil.nip}'
                        : (profil.nik != null ? 'NIK ${profil.nik}' : null),
                    baris2: profil.opdNama,
                    chip: profil.jabatan ?? 'Petugas Lapangan',
                    warnaChip: AppTheme.hijau,
                  ),
          ),
          const SizedBox(height: 22),
          _RingkasanTugas(onPindahTab: onPindahTab),
          const SizedBox(height: 22),
          const SeksiUcapanBupati(),
          const SizedBox(height: 22),
          const SeksiInformasi(maksimal: 3),
          const SizedBox(height: 24),
          _MenuPegawai(onPindahTab: onPindahTab),
          const SizedBox(height: 24),
          const _TugasTerbaru(),
        ],
      ),
    );
  }
}

// ============================================================
// RINGKASAN ANGKA
// ============================================================
class _RingkasanTugas extends ConsumerWidget {
  const _RingkasanTugas({required this.onPindahTab});

  final void Function(int) onPindahTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final baru = ref.watch(tugasBaruProvider).length;
    final aktif = ref.watch(tugasAktifProvider).length;
    final selesai = ref.watch(tugasSelesaiProvider).length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _Angka(
              nilai: baru,
              label: 'Tugas baru',
              ikon: Icons.mark_email_unread_outlined,
              warna: AppTheme.merah,
              onTap: () => onPindahTab(1),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _Angka(
              nilai: aktif,
              label: 'Dikerjakan',
              ikon: Icons.engineering_outlined,
              warna: AppTheme.primer,
              onTap: () => onPindahTab(1),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _Angka(
              nilai: selesai,
              label: 'Selesai',
              ikon: Icons.task_alt,
              warna: AppTheme.hijau,
              onTap: () => onPindahTab(2),
            ),
          ),
        ],
      ),
    );
  }
}

class _Angka extends StatelessWidget {
  const _Angka({
    required this.nilai,
    required this.label,
    required this.ikon,
    required this.warna,
    required this.onTap,
  });

  final int nilai;
  final String label;
  final IconData ikon;
  final Color warna;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.kartu,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: AppTheme.bayangan,
            color: AppTheme.kartu,
          ),
          child: Column(
            children: [
              Icon(ikon, color: warna, size: 22),
              const SizedBox(height: 6),
              Text(
                '$nilai',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: warna,
                  height: 1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppTheme.teksLembut,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// MENU PEGAWAI
// ============================================================
class _MenuPegawai extends StatelessWidget {
  const _MenuPegawai({required this.onPindahTab});

  final void Function(int) onPindahTab;

  @override
  Widget build(BuildContext context) {
    final menu = <_ItemMenu>[
      _ItemMenu(
        ikon: Icons.how_to_reg_outlined,
        judul: 'Terima Tugas',
        catatan: 'Tugas baru dari admin OPD',
        warna: AppTheme.primer,
        onTap: () => onPindahTab(1),
      ),
      _ItemMenu(
        ikon: Icons.task_alt,
        judul: 'Penyelesaian Tugas',
        catatan: 'Uraian, foto bukti & titik GPS',
        warna: AppTheme.hijau,
        onTap: () => onPindahTab(2),
      ),
      _ItemMenu(
        ikon: Icons.workspace_premium_outlined,
        judul: 'Scoring',
        catatan: 'Penilaian kinerja — segera hadir',
        warna: AppTheme.ungu,
        onTap: null,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LabelSeksi(teks: 'Menu Petugas'),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              for (final m in menu)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _KartuMenu(item: m),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ItemMenu {
  const _ItemMenu({
    required this.ikon,
    required this.judul,
    required this.catatan,
    required this.warna,
    required this.onTap,
  });

  final IconData ikon;
  final String judul;
  final String catatan;
  final Color warna;
  final VoidCallback? onTap;
}

class _KartuMenu extends StatelessWidget {
  const _KartuMenu({required this.item});

  final _ItemMenu item;

  @override
  Widget build(BuildContext context) {
    final nonaktif = item.onTap == null;

    return Material(
      color: AppTheme.kartu,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: item.onTap,
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: AppTheme.bayangan,
            color: AppTheme.kartu,
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: item.warna.withAlpha(nonaktif ? 16 : 30),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Icon(
                  item.ikon,
                  color: nonaktif
                      ? item.warna.withAlpha(120)
                      : item.warna,
                  size: 22,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.judul,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: nonaktif ? AppTheme.teksLembut : AppTheme.teks,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.catatan,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.teksLembut,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: nonaktif ? AppTheme.garis : AppTheme.teksLembut,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// TUGAS TERBARU
// ============================================================
class _TugasTerbaru extends ConsumerWidget {
  const _TugasTerbaru();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aktif = ref.watch(tugasAktifProvider);
    final foto = ref.watch(fotoUtamaTugasProvider).valueOrNull ?? const {};
    final tampil = aktif.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LabelSeksi(
          teks: 'Tugas Berjalan',
          catatan: 'Diperbarui otomatis begitu ada penugasan baru',
        ),
        const SizedBox(height: 10),
        if (tampil.isEmpty)
          const PesanKosongBeranda(
            'Tidak ada tugas berjalan. Anda akan mendengar bunyi '
            'pemberitahuan begitu admin OPD menugaskan aduan kepada Anda.',
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                for (final Laporan l in tampil)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: KartuTugas(laporan: l, fotoUrl: foto[l.id]),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
