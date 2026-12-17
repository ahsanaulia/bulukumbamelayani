// lib/features/notifikasi/presentation/widgets/pemantau_notifikasi.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/bunyi_service.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../data/notifikasi_model.dart';
import '../pages/notifikasi_page.dart';
import '../providers/notifikasi_providers.dart';

/// Membungkus sebuah shell aplikasi dan memantau tabel `notifikasi` secara
/// realtime. Begitu ada baris baru: HP berbunyi, bergetar, dan sebuah pita
/// muncul di atas layar.
class PemantauNotifikasi extends ConsumerStatefulWidget {
  const PemantauNotifikasi({super.key, required this.anak});

  final Widget anak;

  @override
  ConsumerState<PemantauNotifikasi> createState() => _PemantauNotifikasiState();
}

class _PemantauNotifikasiState extends ConsumerState<PemantauNotifikasi> {
  final Set<String> _dikenal = <String>{};
  bool _snapshotPertama = true;

  void _periksa(List<Notifikasi> daftar) {
    if (_snapshotPertama) {
      _snapshotPertama = false;
      _dikenal
        ..clear()
        ..addAll(daftar.map((n) => n.id));
      return;
    }

    final baru = daftar.where((n) => !_dikenal.contains(n.id)).toList();
    _dikenal.addAll(daftar.map((n) => n.id));
    if (baru.isEmpty) return;

    BunyiNotifikasi.mainkan();
    if (!mounted) return;

    final utama = baru.first;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger
      ?..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 6),
          backgroundColor: utama.darurat ? AppTheme.merah : AppTheme.primerTua,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(12, 12, 12, 86),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Row(
            children: [
              Icon(
                utama.darurat
                    ? Icons.warning_amber_rounded
                    : Icons.notifications_active,
                color: Colors.white,
                size: 22,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      baru.length > 1
                          ? '${baru.length} pemberitahuan baru'
                          : utama.judul,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      utama.isi,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          action: SnackBarAction(
            label: 'LIHAT',
            textColor: AppTheme.emasMuda,
            onPressed: () => bukaNotifikasi(context),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<List<Notifikasi>>>(notifikasiProvider, (_, next) {
      final daftar = next.valueOrNull;
      if (daftar != null) _periksa(daftar);
    });

    // Pastikan aliran benar-benar berlangganan walau belum ada yang menonton.
    ref.watch(notifikasiProvider);

    return widget.anak;
  }
}

/// Lonceng notifikasi dengan penghitung — dipakai di header beranda.
class TombolNotifikasi extends ConsumerWidget {
  const TombolNotifikasi({super.key, this.warna = Colors.white});

  final Color warna;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jumlah = ref.watch(jumlahNotifikasiBaruProvider);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          tooltip: 'Pemberitahuan',
          onPressed: () => bukaNotifikasi(context),
          icon: Icon(Icons.notifications_none, color: warna),
        ),
        if (jumlah > 0)
          Positioned(
            right: 4,
            top: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              constraints: const BoxConstraints(minWidth: 17),
              decoration: BoxDecoration(
                color: AppTheme.merah,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white, width: 1.4),
              ),
              child: Text(
                jumlah > 99 ? '99+' : '$jumlah',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 9.5,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
