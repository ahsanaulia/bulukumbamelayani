// lib/features/dashboard/presentation/pages/crud_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/theme/app_theme.dart';
import '../../../auth/domain/entities/app_role.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../widgets/monitor_widgets.dart';
import 'informasi_admin_page.dart';
import 'kategori_page.dart';
import 'master_pages.dart';
import 'pengguna_page.dart';
import 'ucapan_admin_page.dart';

class MenuCrud {
  const MenuCrud(this.judul, this.catatan, this.ikon, this.warna, {this.kode});

  final String judul;
  final String catatan;
  final IconData ikon;
  final Color warna;

  /// Penanda halaman yang sudah tersedia. Null = form belum dibuat.
  final String? kode;
}

const List<MenuCrud> kMenuCrud = [
  MenuCrud(
    'Identitas Daerah',
    'Logo, nama aplikasi, nama & foto Bupati',
    Icons.account_balance,
    AppTheme.primer,
    kode: 'daerah',
  ),
  MenuCrud(
    'Organisasi Perangkat Daerah',
    'Tambah, ubah, nonaktifkan OPD',
    Icons.apartment_outlined,
    AppTheme.primerTerang,
    kode: 'opd',
  ),
  MenuCrud(
    'Kategori Aduan',
    'Pilihan kategori di aplikasi warga beserta target waktu layanan',
    Icons.category_outlined,
    AppTheme.ungu,
    kode: 'kategori',
  ),
  MenuCrud(
    'Wilayah',
    'Kecamatan dan desa/kelurahan',
    Icons.map_outlined,
    AppTheme.emasTua,
    kode: 'wilayah',
  ),
  MenuCrud(
    'Pekerjaan',
    'Daftar pekerjaan untuk profil masyarakat',
    Icons.work_outline,
    AppTheme.hijau,
    kode: 'pekerjaan',
  ),
  MenuCrud(
    'Pengguna & Role',
    'Admin OPD, pegawai, dan hak aksesnya',
    Icons.manage_accounts_outlined,
    AppTheme.primer,
    kode: 'pengguna',
  ),
  MenuCrud(
    'Verifikasi Masyarakat',
    'Periksa NIK dan aktifkan akun warga',
    Icons.how_to_reg_outlined,
    AppTheme.hijau,
    kode: 'verifikasi-warga',
  ),
  MenuCrud(
    'Verifikasi Pegawai',
    'Sahkan data NIP dan penempatan OPD',
    Icons.badge_outlined,
    AppTheme.primerTerang,
    kode: 'pengguna',
  ),
  MenuCrud(
    'Ucapan Bupati',
    'Personal, komunal (desa/kecamatan/usia/gender/pekerjaan), broadcast',
    Icons.campaign_outlined,
    AppTheme.emas,
    kode: 'ucapan',
  ),
  MenuCrud(
    'Informasi & Pembangunan',
    'Pengumuman yang tampil di beranda masyarakat',
    Icons.article_outlined,
    AppTheme.ungu,
    kode: 'informasi',
  ),
];

class CrudPage extends ConsumerWidget {
  const CrudPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(roleProvider);
    final lebar = layarLebar(context);

    if (role != AppRole.adminUtama) {
      return const PesanKosongMonitor(
        ikon: Icons.lock_outline,
        judul: 'Khusus admin utama',
        catatan: 'Menu pengelolaan data hanya dapat dibuka oleh admin '
            'Dinas Kominfo.',
      );
    }

    return ListView(
      padding: EdgeInsets.all(lebar ? 20 : 14),
      children: [
        const Text(
          'Pengelolaan data',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppTheme.teks,
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'Tabel utama, verifikasi akun, serta penerbitan ucapan dan informasi.',
          style: TextStyle(fontSize: 12, color: AppTheme.teksLembut),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, c) {
            var kolom = c.maxWidth ~/ 300;
            if (kolom < 1) kolom = 1;
            if (kolom > 4) kolom = 4;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: kMenuCrud.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: kolom,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 104,
              ),
              itemBuilder: (context, i) => _KartuMenu(menu: kMenuCrud[i]),
            );
          },
        ),
      ],
    );
  }
}

class _KartuMenu extends StatelessWidget {
  const _KartuMenu({required this.menu});

  final MenuCrud menu;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        final halaman = switch (menu.kode) {
          'daerah' => const DaerahPage(),
          'opd' => const OpdPage(),
          'kategori' => const KategoriPage(),
          'wilayah' => const WilayahPage(),
          'pekerjaan' => const PekerjaanPage(),
          'pengguna' => const PenggunaPage(),
          'verifikasi-warga' => const PenggunaPage(tabAwal: 1),
          'ucapan' => const UcapanAdminPage(),
          'informasi' => const InformasiAdminPage(),
          _ => null,
        };
        if (halaman == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Form ${menu.judul} sedang disiapkan.')),
          );
          return;
        }
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => halaman),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.kartu,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppTheme.bayangan,
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: menu.warna.withAlpha(30),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Icon(menu.ikon, color: menu.warna, size: 23),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    menu.judul,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.teks,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    menu.catatan,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.teksLembut,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
