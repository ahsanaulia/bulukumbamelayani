// lib/features/informasi/presentation/pages/informasi_pages.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../data/informasi_model.dart';
import '../providers/informasi_providers.dart';

// ============================================================
// DETAIL
// ============================================================
class InformasiDetailPage extends StatelessWidget {
  const InformasiDetailPage({super.key, required this.informasi});

  final Informasi informasi;

  @override
  Widget build(BuildContext context) {
    final i = informasi;
    return Scaffold(
      backgroundColor: AppTheme.unguTua,
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.gradasiUnguGelap),
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => Navigator.of(context).pop(),
                            child: const Padding(
                              padding: EdgeInsets.all(9),
                              child: Icon(Icons.arrow_back,
                                  size: 20, color: AppTheme.unguTua),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: MediaQuery.of(context).size.height * 0.22),
                    const Padding(
                      padding: EdgeInsets.only(left: 10),
                      child: Text(
                        'PENGUMUMAN KOMINFO',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Container(
                              width: 88,
                              height: 88,
                              decoration: const BoxDecoration(
                                color: AppTheme.unguTua,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                i.pembangunan
                                    ? Icons.construction
                                    : Icons.campaign,
                                size: 40,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  i.judul,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    height: 1.25,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  tanggalIndo(i.publishedAt),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xCCFFFFFF),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: AppTheme.bayangan,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        i.isi,
                        style: const TextStyle(
                          fontSize: 15.5,
                          height: 1.6,
                          color: AppTheme.teks,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// DAFTAR (tab Umum / Pembangunan)
// ============================================================
class DaftarInformasiPage extends ConsumerStatefulWidget {
  const DaftarInformasiPage({
    super.key,
    this.jenisAwal,
    this.tanpaAppBar = false,
  });

  final String? jenisAwal;

  /// true bila dipakai sebagai tab di dalam shell masyarakat.
  final bool tanpaAppBar;

  @override
  ConsumerState<DaftarInformasiPage> createState() =>
      _DaftarInformasiPageState();
}

class _DaftarInformasiPageState extends ConsumerState<DaftarInformasiPage> {
  late String? _jenis = widget.jenisAwal;

  @override
  Widget build(BuildContext context) {
    final daftar = ref.watch(informasiListProvider(_jenis));

    final isi = Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                _FilterChip(
                  label: 'Semua',
                  aktif: _jenis == null,
                  onTap: () => setState(() => _jenis = null),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Umum',
                  aktif: _jenis == 'umum',
                  onTap: () => setState(() => _jenis = 'umum'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Pembangunan',
                  aktif: _jenis == 'pembangunan',
                  onTap: () => setState(() => _jenis = 'pembangunan'),
                ),
              ],
            ),
          ),
          Expanded(
            child: daftar.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Gagal memuat: $e')),
              data: (list) {
                if (list.isEmpty) {
                  return const Center(child: Text('Belum ada informasi.'));
                }
                return RefreshIndicator(
                  onRefresh: () async =>
                      ref.invalidate(informasiListProvider(_jenis)),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) =>
                        _BarisInformasi(informasi: list[i]),
                  ),
                );
              },
            ),
          ),
        ],
    );

    if (widget.tanpaAppBar) return isi;
    return Scaffold(
      appBar: AppBar(title: const Text('Informasi')),
      body: isi,
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  final String label;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: aktif,
      onSelected: (_) => onTap(),
    );
  }
}

class _BarisInformasi extends StatelessWidget {
  const _BarisInformasi({required this.informasi});

  final Informasi informasi;

  @override
  Widget build(BuildContext context) {
    final i = informasi;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => InformasiDetailPage(informasi: i),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.garis),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 74,
                height: 74,
                child: Container(
                  color: i.pembangunan
                      ? AppTheme.emasMuda
                      : AppTheme.primerMuda,
                  child: Icon(
                    i.pembangunan
                        ? Icons.construction
                        : Icons.article_outlined,
                    color: i.pembangunan ? AppTheme.emasTua : AppTheme.primer,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ChipJenis(informasi: i),
                  const SizedBox(height: 6),
                  Text(
                    i.judul,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${i.sumber} · ${tanggalIndo(i.publishedAt)}',
                    style: const TextStyle(fontSize: 11.5, color: Colors.grey),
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

class _ChipJenis extends StatelessWidget {
  const _ChipJenis({required this.informasi});

  final Informasi informasi;

  @override
  Widget build(BuildContext context) {
    final warna = informasi.pembangunan ? AppTheme.info : AppTheme.primer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: warna,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        informasi.labelJenis,
        style: const TextStyle(
          fontSize: 10.5,
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
