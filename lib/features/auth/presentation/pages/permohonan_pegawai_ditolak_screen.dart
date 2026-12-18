// lib/features/auth/presentation/pages/permohonan_pegawai_ditolak_screen.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/auth_providers.dart';

class PermohonanPegawaiDitolakScreen extends ConsumerWidget {
  const PermohonanPegawaiDitolakScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nama = ref.watch(profilProvider).valueOrNull?.namaLengkap ?? '-';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.block_outlined, size: 64, color: Colors.red),
                const SizedBox(height: 18),
                const Text(
                  'Permohonan ditolak',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Text(
                  'Permohonan akun pegawai OPD atas nama $nama tidak '
                  'disetujui admin. Silakan hubungi Dinas Kominfo Kabupaten '
                  'Bulukumba bila ini keliru.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 26),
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
