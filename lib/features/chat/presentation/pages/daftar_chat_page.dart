// lib/features/chat/presentation/pages/daftar_chat_page.dart
//
// Menu "Balas Chat" pada dasbor Dinas Kominfo — dua tab:
//   Warga : utas dari masyarakat
//   OPD   : utas koordinasi dengan admin OPD

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../master/presentation/providers/master_providers.dart';
import '../../data/chat_models.dart';
import '../providers/chat_providers.dart';
import 'chat_page.dart';

class DaftarChatPage extends ConsumerStatefulWidget {
  const DaftarChatPage({super.key});

  @override
  ConsumerState<DaftarChatPage> createState() => _DaftarChatPageState();
}

class _DaftarChatPageState extends ConsumerState<DaftarChatPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: Colors.white,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 16, 18, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Balas Chat',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.teks,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Percakapan langsung dengan warga dan dengan admin OPD.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.teksLembut,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              TabBar(
                controller: _tab,
                labelColor: AppTheme.primer,
                unselectedLabelColor: AppTheme.teksLembut,
                indicatorColor: AppTheme.primer,
                labelStyle: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
                tabs: const [
                  Tab(text: 'Warga'),
                  Tab(text: 'OPD'),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: const [
              _DaftarUtas(jenis: 'warga_kominfo'),
              _TabOpd(),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// DAFTAR UTAS
// ============================================================
class _DaftarUtas extends ConsumerWidget {
  const _DaftarUtas({required this.jenis});
  final String jenis;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(daftarUtasProvider(jenis));

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            pesanChatError(e),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.merah),
          ),
        ),
      ),
      data: (list) {
        final isi = list.where((c) => c.jumlahPesan > 0).toList();
        if (isi.isEmpty) {
          return const _KosongUtas();
        }
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(daftarUtasProvider(jenis)),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
            itemCount: isi.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) => _KartuUtas(utas: isi[i]),
          ),
        );
      },
    );
  }
}

class _KartuUtas extends StatelessWidget {
  const _KartuUtas({required this.utas});
  final Percakapan utas;

  @override
  Widget build(BuildContext context) {
    final belum = utas.belumDibacaKominfo;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => bukaChatUtas(
          context,
          utas.id,
          judul: utas.judul,
          keterangan: utas.keteranganLawan,
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: AppTheme.bayangan,
            color: Colors.white,
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: utas.dariWarga
                    ? AppTheme.primerMuda
                    : AppTheme.emasMuda,
                backgroundImage: (utas.avatarLawan ?? '').isEmpty
                    ? null
                    : NetworkImage(utas.avatarLawan!),
                child: (utas.avatarLawan ?? '').isEmpty
                    ? Text(
                        utas.inisial,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: utas.dariWarga
                              ? AppTheme.primer
                              : AppTheme.emasTua,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            utas.judul,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.teks,
                            ),
                          ),
                        ),
                        if (utas.pesanTerakhirAt != null)
                          Text(
                            waktuLalu(utas.pesanTerakhirAt),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.teksLembut,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            utas.pesanTerakhir ?? 'Belum ada pesan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: belum > 0
                                  ? AppTheme.teks
                                  : AppTheme.teksLembut,
                              fontWeight: belum > 0
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                        if (belum > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.merah,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '$belum',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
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
// TAB OPD — daftar utas + tombol memulai utas baru ke sebuah OPD
// ============================================================
class _TabOpd extends ConsumerWidget {
  const _TabOpd();

  Future<void> _mulai(BuildContext context, WidgetRef ref) async {
    final daftar = ref.read(opdListProvider).valueOrNull ?? const [];
    if (daftar.isEmpty) return;

    final pilihan = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 2, 20, 10),
              child: Text(
                'Mulai percakapan dengan OPD',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
            for (final o in daftar)
              ListTile(
                leading: const Icon(Icons.apartment_outlined),
                title: Text(o.nama, style: const TextStyle(fontSize: 14)),
                subtitle: o.singkatan == null ? null : Text(o.singkatan!),
                onTap: () => Navigator.of(ctx).pop(o.id),
              ),
          ],
        ),
      ),
    );
    if (pilihan == null) return;

    final id = await ref.read(aksiChatProvider.notifier).bukaUtasOpd(pilihan);
    if (id == null || !context.mounted) return;
    final nama = daftar.firstWhere((o) => o.id == pilihan).nama;
    await bukaChatUtas(context, id, judul: nama, keterangan: 'Admin OPD');
    ref.invalidate(daftarUtasProvider('kominfo_opd'));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Stack(
      children: [
        const _DaftarUtas(jenis: 'kominfo_opd'),
        Positioned(
          left: 18,
          bottom: 18,
          child: FloatingActionButton.extended(
            heroTag: 'chat-opd',
            onPressed: () => _mulai(context, ref),
            backgroundColor: AppTheme.primer,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_comment_outlined),
            label: const Text('Chat OPD'),
          ),
        ),
      ],
    );
  }
}

class _KosongUtas extends StatelessWidget {
  const _KosongUtas();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: const BoxDecoration(
                color: AppTheme.primerMuda,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.forum_outlined,
                  size: 32, color: AppTheme.primer),
            ),
            const SizedBox(height: 14),
            const Text(
              'Belum ada percakapan',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.teks,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
