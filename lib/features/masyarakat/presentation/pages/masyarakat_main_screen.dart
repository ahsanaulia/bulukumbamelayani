// lib/features/masyarakat/presentation/pages/masyarakat_main_screen.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/theme/app_theme.dart';
import '../../../auth/domain/entities/profil.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../laporan/presentation/pages/daftar_aduan_page.dart';
import '../../../laporan/presentation/pages/daftar_penyelesaian_page.dart';
import '../../../laporan/presentation/providers/laporan_providers.dart';
import '../../../chat/presentation/pages/daftar_chat_saya_page.dart';
import '../../../chat/presentation/providers/chat_providers.dart';
import '../../../notifikasi/presentation/widgets/pemantau_notifikasi.dart';
import '../providers/masyarakat_providers.dart';
import 'beranda_page.dart';

/// Indeks tab: 0 Beranda · 1 Daftar Aduan · 2 Daftar Penyelesaian · 3 Profil
class MasyarakatMainScreen extends ConsumerStatefulWidget {
  const MasyarakatMainScreen({super.key});

  @override
  ConsumerState<MasyarakatMainScreen> createState() =>
      _MasyarakatMainScreenState();
}

class _MasyarakatMainScreenState extends ConsumerState<MasyarakatMainScreen> {
  static const List<String> _judul = [
    'Beranda',
    'Aduan Saya',
    'Penyelesaian',
    'Profil Saya',
  ];

  Future<void> _konfirmasiKeluar() async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari aplikasi?'),
        content: const Text(
          'Anda perlu memasukkan NIK dan kata sandi lagi untuk masuk.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (ya == true) {
      await ref.read(profilProvider.notifier).logout();
    }
  }

  void _pindah(int index) =>
      ref.read(selectedTabIndexProvider.notifier).state = index;

  Future<void> _hubungiAdmin() => bukaDaftarChatSaya(context);

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(selectedTabIndexProvider);
    final jumlahAduan =
        (ref.watch(laporanSayaProvider).valueOrNull ?? const []).length;

    final halaman = [
      BerandaPage(onKeluar: _konfirmasiKeluar),
      const DaftarAduanPage(),
      const DaftarPenyelesaianPage(),
      _ProfilTab(onKeluar: _konfirmasiKeluar),
    ];

    return PemantauNotifikasi(
      anak: PopScope(
        // Tombol back perangkat: kembali ke beranda dulu, jangan keluar app.
        canPop: tab == 0,
        onPopInvokedWithResult: (sudahKeluar, _) {
          if (!sudahKeluar) _pindah(0);
        },
        child: Scaffold(
      // Beranda memakai header melengkungnya sendiri.
      appBar: tab == 0
          ? null
          : AppBar(
              // Tombol kembali, BUKAN keluar — agar tidak salah tekan.
              automaticallyImplyLeading: false,
              leading: IconButton(
                tooltip: 'Kembali ke beranda',
                onPressed: () => _pindah(0),
                icon: const Icon(Icons.arrow_back),
              ),
              title: Text(_judul[tab]),
              actions: [
                if (tab == 1 && jumlahAduan > 0)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        '$jumlahAduan aduan',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ),
                const TombolNotifikasi(),
                const SizedBox(width: 4),
              ],
            ),
      body: halaman[tab],
      bottomNavigationBar: BottomAppBar(
        color: Colors.white,
        elevation: 8,
        height: 66,
        padding: EdgeInsets.zero,
        child: Row(
          children: [
            _ItemNav(
              ikon: Icons.home_outlined,
              ikonAktif: Icons.home_rounded,
              label: 'Beranda',
              warna: AppTheme.primer,
              aktif: tab == 0,
              onTap: () => _pindah(0),
            ),
            _ItemNav(
              ikon: Icons.inbox_outlined,
              ikonAktif: Icons.inbox_rounded,
              label: 'Aduan Saya',
              warna: const Color(0xFF009688),
              aktif: tab == 1,
              onTap: () => _pindah(1),
            ),
            _ItemNavAksi(
              ikon: Icons.chat_bubble_outline,
              label: 'Hubungi Admin',
              warna: Colors.deepOrange,
              lencana: ref.watch(belumDibacaSayaProvider),
              onTap: _hubungiAdmin,
            ),
            _ItemNav(
              ikon: Icons.task_alt_outlined,
              ikonAktif: Icons.task_alt,
              label: 'Penyelesaian',
              warna: const Color(0xFF7E57C2),
              aktif: tab == 2,
              onTap: () => _pindah(2),
            ),
            _ItemNav(
              ikon: Icons.person_outline,
              ikonAktif: Icons.person_rounded,
              label: 'Profil',
              warna: const Color(0xFFD81B60),
              aktif: tab == 3,
              onTap: () => _pindah(3),
            ),
          ],
        ),
      ),
        ),
      ),
    );
  }
}

class _ItemNavAksi extends StatelessWidget {
  const _ItemNavAksi({
    required this.ikon,
    required this.label,
    required this.warna,
    required this.onTap,
    this.lencana = 0,
  });

  final IconData ikon;
  final String label;
  final Color warna;
  final int lencana;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Badge(
              isLabelVisible: lencana > 0,
              label: Text('$lencana'),
              backgroundColor: AppTheme.merah,
              child: Icon(ikon, size: 23, color: warna),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: warna,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemNav extends StatelessWidget {
  const _ItemNav({
    required this.ikon,
    required this.ikonAktif,
    required this.label,
    required this.warna,
    required this.aktif,
    required this.onTap,
  });

  final IconData ikon;
  final IconData ikonAktif;
  final String label;
  final Color warna;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Ikon selalu berwarna (navbar berwarna-warni); ketebalan teks &
    // bentuk ikon yang membedakan tab aktif, bukan warnanya.
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(aktif ? ikonAktif : ikon, size: 23, color: warna),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: warna,
                fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// TAB PROFIL
// ============================================================
class _ProfilTab extends ConsumerWidget {
  const _ProfilTab({required this.onKeluar});

  final Future<void> Function() onKeluar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profilAsync = ref.watch(profilProvider);

    return profilAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppTheme.merah),
              const SizedBox(height: 12),
              Text(pesanError(e), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => ref.read(profilProvider.notifier).muatUlang(),
                icon: const Icon(Icons.refresh),
                label: const Text('Muat ulang'),
              ),
            ],
          ),
        ),
      ),
      data: (profil) {
        if (profil == null) {
          return const Center(child: Text('Profil tidak ditemukan'));
        }
        return RefreshIndicator(
          onRefresh: () => ref.read(profilProvider.notifier).muatUlang(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              _KartuIdentitas(profil: profil),
              const SizedBox(height: 16),
              _KotakData(
                anak: [
                  _BarisData(
                    ikon: Icons.credit_card,
                    label: 'NIK',
                    nilai: profil.nik ?? '-',
                  ),
                  _BarisData(
                    ikon: Icons.wc,
                    label: 'Jenis kelamin',
                    nilai: profil.jenisKelamin == 'L'
                        ? 'Laki-laki'
                        : profil.jenisKelamin == 'P'
                            ? 'Perempuan'
                            : '-',
                  ),
                  _BarisData(
                    ikon: Icons.cake_outlined,
                    label: 'Umur',
                    nilai: profil.umur == null ? '-' : '${profil.umur} tahun',
                  ),
                  _BarisData(
                    ikon: Icons.phone_outlined,
                    label: 'Nomor HP',
                    nilai: profil.noHp ?? '-',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _KotakData(
                anak: [
                  _BarisData(
                    ikon: Icons.location_on_outlined,
                    label: 'Alamat',
                    nilai: [
                      if (profil.alamat?.isNotEmpty == true) profil.alamat!,
                      profil.alamatRingkas,
                    ].join('\n'),
                  ),
                  _BarisData(
                    ikon: Icons.work_outline,
                    label: 'Pekerjaan',
                    nilai: profil.pekerjaanTampil,
                  ),
                  _BarisData(
                    ikon: Icons.verified_user_outlined,
                    label: 'Status verifikasi',
                    nilai: profil.isVerified
                        ? 'Terverifikasi admin'
                        : 'Menunggu verifikasi admin',
                  ),
                ],
              ),
              const SizedBox(height: 22),
              OutlinedButton.icon(
                onPressed: onKeluar,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.merah,
                  side: const BorderSide(color: Color(0xFFF0C9C9)),
                ),
                icon: const Icon(Icons.logout),
                label: const Text('Keluar'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _KartuIdentitas extends StatelessWidget {
  const _KartuIdentitas({required this.profil});

  final Profil profil;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primerTua, AppTheme.primer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.bayangan,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor: Colors.white,
            backgroundImage: profil.avatarUrl == null
                ? null
                : NetworkImage(profil.avatarUrl!),
            child: profil.avatarUrl != null
                ? null
                : Text(
                    profil.inisial,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primer,
                    ),
                  ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profil.namaLengkap,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  profil.alamatRingkas,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xCCFFFFFF),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x33FFFFFF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    profil.pekerjaanTampil,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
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

class _KotakData extends StatelessWidget {
  const _KotakData({required this.anak});

  final List<Widget> anak;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.kartu,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.bayangan,
      ),
      child: Column(children: anak),
    );
  }
}

class _BarisData extends StatelessWidget {
  const _BarisData({
    required this.ikon,
    required this.label,
    required this.nilai,
  });

  final IconData ikon;
  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      minLeadingWidth: 34,
      leading: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: AppTheme.primerMuda,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Icon(ikon, color: AppTheme.primer, size: 18),
      ),
      title: Text(
        label,
        style: const TextStyle(fontSize: 12, color: AppTheme.teksLembut),
      ),
      subtitle: Text(
        nilai,
        style: const TextStyle(
          fontSize: 14.5,
          color: AppTheme.teks,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
