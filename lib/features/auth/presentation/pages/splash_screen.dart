// lib/features/auth/presentation/pages/splash_screen.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../master/presentation/providers/master_providers.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/logo_daerah.dart';

/// Layar tunggu saat profil pengguna dimuat.
/// Navigasi ditangani sepenuhnya oleh redirect di [appRouterProvider].
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daerah = ref.watch(daerahProvider).valueOrNull;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.primerTua, AppTheme.primer],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              LogoDaerah(url: daerah?.logoUrl, tinggi: 168),
              const SizedBox(height: 24),
              Text(
                daerah?.namaAplikasi ?? AppConstants.appName,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                daerah?.namaKabupaten ?? 'Kabupaten Bulukumba',
                style: const TextStyle(fontSize: 15, color: Colors.white70),
              ),
              const SizedBox(height: 40),
              const SizedBox(
                width: 34,
                height: 34,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
