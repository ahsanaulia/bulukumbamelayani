// lib/features/chat/presentation/widgets/tombol_chat.dart
//
// Ikon "Hubungi" berlencana untuk header beranda warga dan beranda pegawai.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/theme/app_theme.dart';
import '../pages/chat_page.dart';
import '../providers/chat_providers.dart';

class TombolChat extends ConsumerWidget {
  const TombolChat({super.key, this.judul, this.keterangan});

  final String? judul;
  final String? keterangan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final belum = ref.watch(belumDibacaSayaProvider);

    return IconButton(
      tooltip: 'Hubungi admin',
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChatPage(judul: judul, keterangan: keterangan),
        ),
      ),
      icon: Badge(
        isLabelVisible: belum > 0,
        label: Text('$belum'),
        backgroundColor: AppTheme.merah,
        child: const Icon(
          Icons.chat_bubble_outline,
          color: Colors.white,
          size: 22,
        ),
      ),
    );
  }
}
