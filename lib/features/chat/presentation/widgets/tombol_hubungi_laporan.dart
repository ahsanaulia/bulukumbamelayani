// lib/features/chat/presentation/widgets/tombol_hubungi_laporan.dart
//
// Tombol untuk membuka chat yang terikat pada SATU laporan:
//   opd_warga     : admin OPD   ↔ warga pelapor
//   petugas_warga : tim petugas ↔ warga pelapor
//
// Dipakai di detail aduan warga (memulai), panel kontrol admin OPD, dan
// detail tugas petugas. Akses sesungguhnya ditegakkan RLS/RPC di Supabase.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/theme/app_theme.dart';
import '../pages/chat_page.dart';
import '../providers/chat_providers.dart';

class TombolHubungiLaporan extends ConsumerWidget {
  const TombolHubungiLaporan({
    super.key,
    required this.laporanId,
    required this.jenis,
    required this.label,
    required this.judul,
    this.keterangan,
    this.icon = Icons.chat_bubble_outline,
  });

  /// 'opd_warga' | 'petugas_warga'
  final String laporanId;
  final String jenis;
  final String label;
  final String judul;
  final String? keterangan;
  final IconData icon;

  Future<void> _buka(BuildContext context, WidgetRef ref) async {
    try {
      final repo = ref.read(chatRepositoryProvider);
      final id = jenis == 'opd_warga'
          ? await repo.bukaOpdWarga(laporanId)
          : await repo.bukaPetugasWarga(laporanId);
      if (!context.mounted) return;
      await bukaChatUtas(context, id, judul: judul, keterangan: keterangan);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.merah,
          content: Text(pesanChatError(e)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OutlinedButton.icon(
      onPressed: () => _buka(context, ref),
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppTheme.primer,
        side: const BorderSide(color: AppTheme.primer),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
