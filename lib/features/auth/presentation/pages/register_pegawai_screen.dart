// lib/features/auth/presentation/pages/register_pegawai_screen.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/routes/app_routes.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/logo_daerah.dart';
import '../../../master/presentation/providers/master_providers.dart';
import '../providers/auth_providers.dart';

/// Pendaftaran mandiri pegawai OPD -- hanya lewat Google. Akun yang
/// terbentuk TIDAK langsung dapat akses dashboard; harus disetujui admin
/// Kominfo dulu (lihat ProfilNotifier & migrasi 26).
class RegisterPegawaiScreen extends ConsumerWidget {
  const RegisterPegawaiScreen({super.key});

  Future<void> _daftar(BuildContext context, WidgetRef ref) async {
    final berhasil = await ref
        .read(googleSignInControllerProvider.notifier)
        .masukSebagaiPegawai();
    if (!context.mounted || berhasil) return; // sukses → redirect router
    final err = ref.read(googleSignInControllerProvider).error;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesanError(err)), backgroundColor: AppTheme.merah),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sedangProses = ref.watch(googleSignInControllerProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Akun Pegawai OPD')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Column(
                      children: [
                        LogoDaerah(
                          url: ref.watch(daerahProvider).valueOrNull?.logoUrl,
                          tinggi: 96,
                          warnaIkon: AppTheme.primer,
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Khusus Pegawai OPD',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Daftar memakai akun Google kantor/pribadi Anda. '
                          'Akun akan aktif setelah diperiksa dan disetujui '
                          'admin Dinas Kominfo.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.teksLembut),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  OutlinedButton.icon(
                    onPressed:
                        sedangProses ? null : () => _daftar(context, ref),
                    icon: sedangProses
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.2),
                          )
                        : SvgPicture.asset(
                            'assets/icons/google_logo.svg',
                            width: 20,
                            height: 20,
                          ),
                    label: const Text('Daftar dengan Google'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Anda warga/masyarakat?'),
                      TextButton(
                        onPressed: sedangProses
                            ? null
                            : () => context.canPop()
                                ? context.pop()
                                : context.go(AppRoutes.login),
                        child: const Text('Kembali ke halaman masuk'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
