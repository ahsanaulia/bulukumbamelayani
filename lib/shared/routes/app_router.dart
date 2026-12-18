// lib/shared/routes/app_router.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/entities/app_role.dart';
import '../../features/auth/presentation/pages/akun_nonaktif_screen.dart';
import '../../features/auth/presentation/pages/lengkapi_data_warga_screen.dart';
import '../../features/auth/presentation/pages/lengkapi_profil_screen.dart';
import '../../features/auth/presentation/pages/login_screen.dart';
import '../../features/auth/presentation/pages/menunggu_verifikasi_pegawai_screen.dart';
import '../../features/auth/presentation/pages/permohonan_pegawai_ditolak_screen.dart';
import '../../features/auth/presentation/pages/register_pegawai_screen.dart';
import '../../features/auth/presentation/pages/register_screen.dart';
import '../../features/auth/presentation/pages/splash_screen.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/dashboard/presentation/pages/dashboard_shell.dart';
import '../../features/masyarakat/presentation/pages/masyarakat_main_screen.dart';
import '../../features/pegawai/presentation/pages/pegawai_shell.dart';
import 'app_routes.dart';

/// Memberi tahu GoRouter agar mengevaluasi ulang `redirect`
/// setiap kali profil (sesi login) berubah.
class _RouterRefresh extends ChangeNotifier {
  void picu() => notifyListeners();
}

final _routerRefreshProvider = Provider<_RouterRefresh>((ref) {
  final refresh = _RouterRefresh();
  ref.listen(profilProvider, (_, _) => refresh.picu());
  ref.onDispose(refresh.dispose);
  return refresh;
});

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ref.watch(_routerRefreshProvider);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    debugLogDiagnostics: false,

    // --------------------------------------------------------
    // PENENTU SHELL BERDASARKAN ROLE
    // --------------------------------------------------------
    redirect: (context, state) {
      final lokasi = state.matchedLocation;
      final profilAsync = ref.read(profilProvider);
      final adaSesi = ref.read(authRepositoryProvider).user != null;

      // 1. profil masih dimuat → tahan di splash
      if (profilAsync.isLoading) {
        return lokasi == AppRoutes.splash ? null : AppRoutes.splash;
      }

      final diHalamanPublik = AppRoutes.publik.contains(lokasi);

      // 2. belum login → hanya boleh halaman publik
      if (!adaSesi) {
        return diHalamanPublik && lokasi != AppRoutes.splash
            ? null
            : AppRoutes.login;
      }

      final profil = profilAsync.valueOrNull;

      // 3. ada sesi tetapi baris profiles belum ada
      if (profil == null) {
        return lokasi == AppRoutes.lengkapiProfil
            ? null
            : AppRoutes.lengkapiProfil;
      }

      // 4. akun dinonaktifkan admin
      if (!profil.isActive) {
        return lokasi == AppRoutes.akunNonaktif
            ? null
            : AppRoutes.akunNonaktif;
      }

      // 4a. permohonan pendaftaran mandiri pegawai OPD, menunggu/ditolak admin
      if (profil.statusPegawai == 'menunggu') {
        return lokasi == AppRoutes.menungguVerifikasiPegawai
            ? null
            : AppRoutes.menungguVerifikasiPegawai;
      }
      if (profil.statusPegawai == 'ditolak') {
        return lokasi == AppRoutes.permohonanPegawaiDitolak
            ? null
            : AppRoutes.permohonanPegawaiDitolak;
      }

      // 4b. masuk lewat Google: profiles sudah ada tapi NIK belum diisi
      final nikKosong = profil.role == AppRole.masyarakat &&
          (profil.nik == null || profil.nik!.isEmpty);
      if (nikKosong) {
        return lokasi == AppRoutes.lengkapiDataWarga
            ? null
            : AppRoutes.lengkapiDataWarga;
      }

      final beranda = profil.role.homePath;

      // 5. sudah login tapi berada di halaman publik → ke beranda role
      if (diHalamanPublik ||
          lokasi == AppRoutes.lengkapiProfil ||
          lokasi == AppRoutes.lengkapiDataWarga) {
        return beranda;
      }

      // 6. mencoba masuk area role lain → kembalikan ke berandanya
      final areaLain = AppRoutes.areaRole
          .where((a) => a != beranda)
          .any((a) => lokasi == a || lokasi.startsWith('$a/'));
      if (areaLain) return beranda;

      return null;
    },

    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.registerPegawai,
        builder: (_, _) => const RegisterPegawaiScreen(),
      ),
      GoRoute(
        path: AppRoutes.menungguVerifikasiPegawai,
        builder: (_, _) => const MenungguVerifikasiPegawaiScreen(),
      ),
      GoRoute(
        path: AppRoutes.permohonanPegawaiDitolak,
        builder: (_, _) => const PermohonanPegawaiDitolakScreen(),
      ),
      GoRoute(
        path: AppRoutes.lengkapiProfil,
        builder: (_, _) => const LengkapiProfilScreen(),
      ),
      GoRoute(
        path: AppRoutes.lengkapiDataWarga,
        builder: (_, _) => const LengkapiDataWargaScreen(),
      ),
      GoRoute(
        path: AppRoutes.akunNonaktif,
        builder: (_, _) => const AkunNonaktifScreen(),
      ),

      // ----------------------------------------------------
      // APLIKASI MASYARAKAT
      // ----------------------------------------------------
      GoRoute(
        path: AppRoutes.masyarakat,
        builder: (_, _) => const MasyarakatMainScreen(),
      ),

      // ----------------------------------------------------
      // APLIKASI PEGAWAI OPD
      // ----------------------------------------------------
      GoRoute(
        path: AppRoutes.pegawai,
        builder: (_, _) => const PegawaiShell(),
      ),

      // ----------------------------------------------------
      // DASHBOARD ADMIN OPD
      // ----------------------------------------------------
      GoRoute(
        path: AppRoutes.opd,
        builder: (_, _) => const DashboardShell(
          lingkup: LingkupDashboard.opd,
          menu: MenuDashboard.insight,
        ),
        routes: [
          GoRoute(
            path: ':menu',
            builder: (_, state) => DashboardShell(
              lingkup: LingkupDashboard.opd,
              menu: MenuDashboard.dariSlug(state.pathParameters['menu']),
            ),
          ),
        ],
      ),

      // ----------------------------------------------------
      // DASHBOARD KOMINFO / BUPATI
      // ----------------------------------------------------
      GoRoute(
        path: AppRoutes.kominfo,
        builder: (_, _) => const DashboardShell(
          lingkup: LingkupDashboard.kabupaten,
          menu: MenuDashboard.insight,
        ),
        routes: [
          GoRoute(
            path: ':menu',
            builder: (_, state) => DashboardShell(
              lingkup: LingkupDashboard.kabupaten,
              menu: MenuDashboard.dariSlug(state.pathParameters['menu']),
            ),
          ),
        ],
      ),
    ],

    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Halaman tidak ditemukan')),
      body: Center(child: Text('Rute tidak dikenal: ${state.uri}')),
    ),
  );
});

/// Path beranda sesuai role — dipakai tombol "kembali ke beranda".
String berandaUntuk(AppRole? role) => role?.homePath ?? AppRoutes.login;
