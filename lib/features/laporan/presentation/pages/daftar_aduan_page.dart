// lib/features/laporan/presentation/pages/daftar_aduan_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../master/presentation/providers/master_providers.dart';
import '../../data/laporan_models.dart';
import '../providers/laporan_providers.dart';
import 'detail_aduan_page.dart';

class DaftarAduanPage extends ConsumerStatefulWidget {
  const DaftarAduanPage({super.key});

  @override
  ConsumerState<DaftarAduanPage> createState() => _DaftarAduanPageState();
}

class _DaftarAduanPageState extends ConsumerState<DaftarAduanPage> {
  String? _filter; // null = semua

  static const List<(String?, String)> _pilihanFilter = [
    (null, 'Semua'),
    ('diterima', 'Aduan baru'),
    ('diteruskan', 'Diteruskan'),
    ('dikerjakan', 'Dikerjakan'),
    ('ditangguhkan', 'Ditangguhkan'),
    ('selesai', 'Selesai'),
  ];

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(laporanSayaProvider);
    final foto = ref.watch(fotoUtamaProvider).valueOrNull ?? const {};

    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            itemCount: _pilihanFilter.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final (nilai, label) = _pilihanFilter[i];
              return ChoiceChip(
                label: Text(label),
                selected: _filter == nilai,
                onSelected: (_) => setState(() => _filter = nilai),
              );
            },
          ),
        ),
        Expanded(
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => _Kosong(
              ikon: Icons.error_outline,
              judul: 'Gagal memuat aduan',
              catatan: pesanLaporanError(e),
            ),
            data: (semua) {
              final list = _filter == null
                  ? semua
                  : semua.where((l) => l.status == _filter).toList();

              if (list.isEmpty) {
                return _Kosong(
                  ikon: Icons.inbox_outlined,
                  judul: _filter == null
                      ? 'Belum ada aduan'
                      : 'Tidak ada aduan berstatus ini',
                  catatan: _filter == null
                      ? 'Aduan yang Anda kirim akan muncul di sini dan '
                          'terbarui otomatis saat statusnya berubah.'
                      : 'Coba pilih filter lain.',
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) => _KartuAduan(
                  laporan: list[i],
                  fotoUrl: foto[list[i].id],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _KartuAduan extends ConsumerWidget {
  const _KartuAduan({required this.laporan, this.fotoUrl});

  final Laporan laporan;
  final String? fotoUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kategori = ref.watch(kategoriDariIdProvider(laporan.kategoriId));
    final namaJenis = kategori?.nama ?? 'Aduan';

    final opdList = ref.watch(opdListProvider).valueOrNull ?? const [];
    final opd = opdList.where((o) => o.id == laporan.opdId);
    final namaOpd = laporan.opdId == null
        ? 'Menunggu disposisi Dinas Kominfo'
        : (opd.isEmpty ? '-' : opd.first.tampil);

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DetailAduanPage(laporanId: laporan.id),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.kartu,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppTheme.bayangan,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 78,
                height: 78,
                child: fotoUrl == null
                    ? Container(
                        color: AppTheme.primerMuda,
                        child: const Icon(
                          Icons.photo_outlined,
                          color: AppTheme.primer,
                        ),
                      )
                    : Image.network(
                        fotoUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: AppTheme.primerMuda,
                          child: const Icon(
                            Icons.broken_image_outlined,
                            color: AppTheme.primer,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      BadgeStatus(status: laporan.status),
                      const SizedBox(width: 6),
                      BadgePrioritas(prioritas: laporan.prioritas),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    laporan.judul,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                      color: AppTheme.teks,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$namaJenis · $namaOpd',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.teksLembut,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${laporan.nomorTiket ?? '-'} · ${waktuLalu(laporan.createdAt)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.teksLembut,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// KOMPONEN BERSAMA
// ============================================================
class BadgeStatus extends StatelessWidget {
  const BadgeStatus({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final warna = AppTheme.warnaStatus(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: warna.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        AppTheme.labelStatus(status),
        style: TextStyle(
          fontSize: 10,
          color: warna,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class BadgePrioritas extends StatelessWidget {
  const BadgePrioritas({super.key, required this.prioritas});

  final String prioritas;

  /// Sejak migrasi 16 prioritas tidak lagi ditetapkan siapa pun — seluruh
  /// aduan bernilai sama — sehingga lencananya tidak lagi ditampilkan.
  /// Widget dipertahankan agar pemanggil lama tidak perlu diubah.
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _Kosong extends StatelessWidget {
  const _Kosong({
    required this.ikon,
    required this.judul,
    required this.catatan,
  });

  final IconData ikon;
  final String judul;
  final String catatan;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 20, 32, 100),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.primerMuda,
                borderRadius: BorderRadius.circular(24),
              ),
              alignment: Alignment.center,
              child: Icon(ikon, size: 36, color: AppTheme.primer),
            ),
            const SizedBox(height: 16),
            Text(
              judul,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.bold,
                color: AppTheme.teks,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              catatan,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.teksLembut, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
