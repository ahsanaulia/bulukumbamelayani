// lib/features/auth/presentation/pages/lengkapi_profil_screen.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/auth_providers.dart';

/// Muncul bila sesi Auth ada tetapi baris `profiles` belum terbentuk
/// (mis. trigger handle_new_user gagal atau user dibuat manual di dashboard).
class LengkapiProfilScreen extends ConsumerWidget {
  const LengkapiProfilScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sedangMuat = ref.watch(profilProvider).isLoading;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.person_search_outlined,
                  size: 64,
                  color: Colors.orange,
                ),
                const SizedBox(height: 18),
                const Text(
                  'Profil belum lengkap',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Akun Anda sudah terdaftar, tetapi data profil belum '
                  'tersimpan. Silakan muat ulang, atau hubungi admin KOMINFO '
                  'untuk melengkapi data kepegawaian/kependudukan Anda.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 26),
                ElevatedButton.icon(
                  onPressed: sedangMuat
                      ? null
                      : () =>
                          ref.read(profilProvider.notifier).muatUlang(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Muat ulang profil'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => ref.read(profilProvider.notifier).logout(),
                  icon: const Icon(Icons.logout),
                  label: const Text('Keluar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
