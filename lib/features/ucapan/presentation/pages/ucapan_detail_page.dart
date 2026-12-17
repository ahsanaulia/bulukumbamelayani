// lib/features/ucapan/presentation/pages/ucapan_detail_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../master/presentation/providers/master_providers.dart';
import '../../data/ucapan_model.dart';
import '../providers/ucapan_providers.dart';

class UcapanDetailPage extends ConsumerStatefulWidget {
  const UcapanDetailPage({super.key, required this.ucapan});

  final UcapanSaya ucapan;

  @override
  ConsumerState<UcapanDetailPage> createState() => _UcapanDetailPageState();
}

class _UcapanDetailPageState extends ConsumerState<UcapanDetailPage> {
  @override
  void initState() {
    super.initState();
    if (!widget.ucapan.isRead) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(tandaiUcapanDibacaProvider)(widget.ucapan.penerimaId);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.ucapan;
    final daerah = ref.watch(daerahProvider).valueOrNull;

    return Scaffold(
      backgroundColor: AppTheme.primerTua,
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.gradasiBiruTegas),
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
                        _TombolBundar(
                          ikon: Icons.arrow_back,
                          warna: AppTheme.primerTua,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                    SizedBox(height: MediaQuery.of(context).size.height * 0.22),
                    const Padding(
                      padding: EdgeInsets.only(left: 10),
                      child: Text(
                        'PESAN BUPATI BULUKUMBA',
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
                            child: CircleAvatar(
                              radius: 48,
                              backgroundColor: AppTheme.primerTua,
                              backgroundImage: daerah?.fotoBupatiUrl == null
                                  ? null
                                  : NetworkImage(daerah!.fotoBupatiUrl!),
                              child: daerah?.fotoBupatiUrl != null
                                  ? null
                                  : const Icon(Icons.person,
                                      color: Colors.white, size: 46),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  u.judul,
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
                                  waktuLalu(u.waktu),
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
                        u.isi,
                        style: const TextStyle(
                          fontSize: 15.5,
                          height: 1.6,
                          color: AppTheme.teks,
                        ),
                      ),
                      const SizedBox(height: 26),
                      Text(
                        tanggalJamIndo(u.waktu),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.teksLembut,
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

class _TombolBundar extends StatelessWidget {
  const _TombolBundar({
    required this.ikon,
    required this.warna,
    required this.onTap,
  });

  final IconData ikon;
  final Color warna;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Icon(ikon, size: 20, color: warna),
        ),
      ),
    );
  }
}

/// Daftar seluruh ucapan yang diterima warga.
class DaftarUcapanPage extends ConsumerWidget {
  const DaftarUcapanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daftar = ref.watch(ucapanSayaProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pesan dari Bupati')),
      body: daftar.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Gagal memuat: $e')),
        data: (list) {
          if (list.isEmpty) {
            return const Center(child: Text('Belum ada pesan.'));
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(ucapanSayaProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final u = list[i];
                return Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          u.isRead ? Colors.grey.shade300 : AppTheme.hijau,
                      child: Icon(
                        Icons.campaign,
                        color: u.isRead ? Colors.grey.shade700 : Colors.white,
                      ),
                    ),
                    title: Text(
                      u.judul,
                      style: TextStyle(
                        fontWeight:
                            u.isRead ? FontWeight.normal : FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      u.cuplikan,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Text(
                      waktuLalu(u.waktu),
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => UcapanDetailPage(ucapan: u),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
