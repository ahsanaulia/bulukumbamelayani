// lib/features/masyarakat/presentation/pages/beranda_page.dart
//
// SATU PINTU. Menu kategori di bagian bawah beranda DIHAPUS — warga cukup
// menekan satu tombol "Buat Pengaduan", pemilihan kategori terjadi di dalam
// form aduan.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/beranda_bersama.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../informasi/presentation/providers/informasi_providers.dart';
import '../../../laporan/presentation/pages/form_aduan_page.dart';
import '../../../master/presentation/providers/master_providers.dart';
import '../../../notifikasi/presentation/widgets/pemantau_notifikasi.dart';
import '../../../ucapan/presentation/providers/ucapan_providers.dart';

class BerandaPage extends ConsumerWidget {
  const BerandaPage({super.key, required this.onKeluar});

  final Future<void> Function() onKeluar;

  Future<void> _muatUlang(WidgetRef ref) async {
    ref.invalidate(ucapanSayaProvider);
    ref.invalidate(informasiBerandaProvider);
    ref.invalidate(kategoriListProvider);
    await ref.read(profilProvider.notifier).muatUlang();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profil = ref.watch(profilProvider).valueOrNull;

    return RefreshIndicator(
      onRefresh: () => _muatUlang(ref),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          HeaderBeranda(
            onKeluar: onKeluar,
            aksiKiri: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TombolNotifikasi(),
              ],
            ),
            kartu: profil == null
                ? null
                : KartuIdentitasBeranda(
                    nama: profil.namaLengkap,
                    inisial: profil.inisial,
                    avatarUrl: profil.avatarUrl,
                    baris1: profil.nik == null ? null : 'NIK ${profil.nik}',
                    baris2: profil.alamatRingkas,
                    chip: profil.pekerjaanTampil,
                  ),
          ),
          const SizedBox(height: 24),
          const _TombolBuatPengaduan(),
          const SizedBox(height: 26),
          const SeksiUcapanBupati(),
          const SizedBox(height: 22),
          const SeksiInformasi(),
        ],
      ),
    );
  }
}

// ============================================================
// TOMBOL UTAMA — persegi, oranye muda, tulisan biru
// ============================================================
class _TombolBuatPengaduan extends StatelessWidget {
  const _TombolBuatPengaduan();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 168,
        height: 168,
        child: Material(
          color: AppTheme.emasMuda,
          borderRadius: BorderRadius.circular(28),
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: () => bukaFormAduan(context),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppTheme.emas, width: 1.4),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33EFA80B),
                    blurRadius: 22,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.add_a_photo_outlined,
                      size: 30,
                      color: AppTheme.primer,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Buat Pengaduan',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primer,
                      height: 1.2,
                    ),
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
