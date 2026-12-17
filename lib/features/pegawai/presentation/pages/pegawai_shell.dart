// lib/features/pegawai/presentation/pages/pegawai_shell.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/theme/app_theme.dart';
import '../../../auth/domain/entities/profil.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../chat/presentation/pages/chat_page.dart';
import '../../../chat/presentation/providers/chat_providers.dart';
import '../../../notifikasi/presentation/widgets/pemantau_notifikasi.dart';
import '../providers/tugas_providers.dart';
import 'daftar_penyelesaian_pegawai_page.dart';
import 'daftar_tugas_page.dart';
import 'pegawai_beranda_page.dart';

/// Shell aplikasi pegawai/petugas OPD.
/// Tab: 0 Beranda · 1 Daftar Tugas · 2 Daftar Penyelesaian · 3 Profil
class PegawaiShell extends ConsumerStatefulWidget {
  const PegawaiShell({super.key});

  @override
  ConsumerState<PegawaiShell> createState() => _PegawaiShellState();
}

class _PegawaiShellState extends ConsumerState<PegawaiShell> {
  int _tab = 0;

  static const List<String> _judul = [
    'Beranda',
    'Tugas Saya',
    'Penyelesaian',
    'Profil Saya',
  ];

  Future<void> _konfirmasiKeluar() async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari aplikasi?'),
        content: const Text(
          'Anda perlu memasukkan email dan kata sandi lagi untuk masuk.',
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

  void _pindah(int i) => setState(() => _tab = i);

  Future<void> _hubungiAdmin() {
    final opdNama = ref.read(profilProvider).valueOrNull?.opdNama;
    return bukaChatSaya(
      context,
      judul: 'Hubungi Admin',
      keterangan: opdNama == null ? 'Admin OPD' : 'Admin $opdNama',
    );
  }

  @override
  Widget build(BuildContext context) {
    final tugasBaru = ref.watch(tugasBaruProvider).length;
    final tugasAktif = ref.watch(tugasAktifProvider).length;

    final halaman = [
      PegawaiBerandaPage(onKeluar: _konfirmasiKeluar, onPindahTab: _pindah),
      const DaftarTugasPage(),
      const DaftarPenyelesaianPegawaiPage(),
      _ProfilPegawaiTab(onKeluar: _konfirmasiKeluar),
    ];

    return PemantauNotifikasi(
      anak: PopScope(
        // Tombol back perangkat: kembali ke beranda dulu, jangan keluar app.
        canPop: _tab == 0,
        onPopInvokedWithResult: (sudahKeluar, _) {
          if (!sudahKeluar) _pindah(0);
        },
        child: Scaffold(
        appBar: _tab == 0
            ? null
            : AppBar(
                // Tombol kembali, BUKAN keluar — agar tidak salah tekan.
                automaticallyImplyLeading: false,
                leading: IconButton(
                  tooltip: 'Kembali ke beranda',
                  onPressed: () => _pindah(0),
                  icon: const Icon(Icons.arrow_back),
                ),
                title: Text(_judul[_tab]),
                actions: const [
                  TombolNotifikasi(),
                  SizedBox(width: 4),
                ],
              ),
        body: halaman[_tab],
        bottomNavigationBar: NavigationBar(
          height: 66,
          selectedIndex: _tab > 3 ? 0 : _tab,
          onDestinationSelected: (i) {
            if (i == 4) {
              _hubungiAdmin();
              return;
            }
            _pindah(i);
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined, color: AppTheme.primer),
              selectedIcon: Icon(Icons.home_rounded, color: AppTheme.primer),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: tugasAktif > 0,
                label: Text('$tugasAktif'),
                backgroundColor:
                    tugasBaru > 0 ? AppTheme.merah : AppTheme.teksLembut,
                child: const Icon(Icons.assignment_outlined,
                    color: Color(0xFF009688)),
              ),
              selectedIcon:
                  const Icon(Icons.assignment, color: Color(0xFF009688)),
              label: 'Tugas',
            ),
            const NavigationDestination(
              icon: Icon(Icons.fact_check_outlined, color: Color(0xFF7E57C2)),
              selectedIcon: Icon(Icons.fact_check, color: Color(0xFF7E57C2)),
              label: 'Penyelesaian',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline, color: Color(0xFFD81B60)),
              selectedIcon: Icon(Icons.person_rounded, color: Color(0xFFD81B60)),
              label: 'Profil',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: ref.watch(belumDibacaSayaProvider) > 0,
                label: Text('${ref.watch(belumDibacaSayaProvider)}'),
                backgroundColor: AppTheme.merah,
                child: const Icon(Icons.chat_bubble_outline,
                    color: Colors.deepOrange),
              ),
              selectedIcon:
                  const Icon(Icons.chat_bubble, color: Colors.deepOrange),
              label: 'Hubungi Admin',
            ),
          ],
        ),
        ),
      ),
    );
  }
}

// ============================================================
// TAB PROFIL PEGAWAI
// ============================================================
class _ProfilPegawaiTab extends ConsumerWidget {
  const _ProfilPegawaiTab({required this.onKeluar});

  final Future<void> Function() onKeluar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(profilProvider);

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(pesanError(e), textAlign: TextAlign.center),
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
              _KartuProfil(profil: profil),
              const SizedBox(height: 16),
              _Kotak(
                anak: [
                  _Baris(
                    ikon: Icons.badge_outlined,
                    label: 'NIP',
                    nilai: profil.nip ?? '-',
                  ),
                  _Baris(
                    ikon: Icons.apartment_outlined,
                    label: 'Instansi / OPD',
                    nilai: profil.opdNama ?? '-',
                  ),
                  _Baris(
                    ikon: Icons.work_outline,
                    label: 'Jabatan',
                    nilai: profil.jabatan ?? '-',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Kotak(
                anak: [
                  _Baris(
                    ikon: Icons.mail_outline,
                    label: 'Email',
                    nilai: profil.email ?? '-',
                  ),
                  _Baris(
                    ikon: Icons.phone_outlined,
                    label: 'Nomor HP',
                    nilai: profil.noHp ?? '-',
                  ),
                  _Baris(
                    ikon: Icons.verified_user_outlined,
                    label: 'Status akun',
                    nilai: profil.isActive ? 'Aktif' : 'Nonaktif',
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

class _KartuProfil extends StatelessWidget {
  const _KartuProfil({required this.profil});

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
                  profil.opdNama ?? '-',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xCCFFFFFF),
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0x33FFFFFF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    profil.jabatan ?? 'Petugas Lapangan',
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

class _Kotak extends StatelessWidget {
  const _Kotak({required this.anak});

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

class _Baris extends StatelessWidget {
  const _Baris({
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
