// lib/features/dashboard/presentation/pages/dashboard_shell.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/routes/app_routes.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/logo_daerah.dart';
import '../../../auth/domain/entities/app_role.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../master/presentation/providers/master_providers.dart';
import '../../../notifikasi/presentation/widgets/pemantau_notifikasi.dart';
import '../providers/monitor_providers.dart';
import '../widgets/monitor_widgets.dart';
import '../../../chat/presentation/pages/chat_page.dart';
import '../../../chat/presentation/pages/daftar_chat_page.dart';
import 'control_page.dart';
import 'crud_page.dart';
import 'insight_page.dart';
import 'laporan_opd_page.dart';
import 'realisasi_page.dart';

/// Lingkup data yang boleh dilihat dashboard.
enum LingkupDashboard {
  /// Admin OPD: hanya laporan OPD-nya (utama + tag).
  opd,

  /// KOMINFO & Bupati: seluruh kabupaten.
  kabupaten,
}

/// Menu modul monitor.
enum MenuDashboard {
  insight(
    'insight',
    'Insight',
    'Insight Lapor Bulukumba',
    Icons.insights_outlined,
    Icons.insights,
  ),
  laporanOpd(
    'laporan-opd',
    'Aduan',
    'Laporan Masyarakat per OPD',
    Icons.inbox_outlined,
    Icons.inbox,
  ),
  realisasi(
    'realisasi',
    'Realisasi',
    'Realisasi Penyelesaian Laporan',
    Icons.task_alt_outlined,
    Icons.task_alt,
  ),
  control(
    'control',
    'Kontrol',
    'Control Page Aduan Masyarakat',
    Icons.rule_outlined,
    Icons.rule,
  ),
  chat(
    'chat',
    'Chat',
    'Percakapan',
    Icons.forum_outlined,
    Icons.forum,
  ),
  data(
    'data',
    'Data',
    'Pengelolaan Data',
    Icons.storage_outlined,
    Icons.storage,
  );

  const MenuDashboard(
    this.slug,
    this.labelPendek,
    this.judul,
    this.ikon,
    this.ikonAktif,
  );

  final String slug;
  final String labelPendek;
  final String judul;
  final IconData ikon;
  final IconData ikonAktif;

  static MenuDashboard dariSlug(String? slug) {
    for (final m in MenuDashboard.values) {
      if (m.slug == slug) return m;
    }
    return MenuDashboard.insight;
  }

  /// Pengelolaan data hanya untuk admin utama KOMINFO.
  bool get khususAdminUtama => this == MenuDashboard.data;

  /// Chat hanya untuk admin utama (membalas warga & OPD) dan admin OPD
  /// (satu utas ke Dinas Kominfo). Bupati tidak memakainya.
  bool bolehDibuka(AppRole role) {
    if (khususAdminUtama) return role == AppRole.adminUtama;
    if (this == MenuDashboard.chat) {
      return role == AppRole.adminUtama || role == AppRole.adminOpd;
    }
    return true;
  }
}

class DashboardShell extends ConsumerWidget {
  const DashboardShell({
    super.key,
    required this.lingkup,
    required this.menu,
  });

  final LingkupDashboard lingkup;
  final MenuDashboard menu;

  String get _root => lingkup == LingkupDashboard.kabupaten
      ? AppRoutes.kominfo
      : AppRoutes.opd;

  void _buka(BuildContext context, MenuDashboard tujuan) {
    if (tujuan == MenuDashboard.insight) {
      context.go(_root);
    } else {
      context.go('$_root/${tujuan.slug}');
    }
  }

  Widget _konten(MenuDashboard m, AppRole role) {
    switch (m) {
      case MenuDashboard.insight:
        return const InsightPage();
      case MenuDashboard.laporanOpd:
        return const LaporanOpdPage();
      case MenuDashboard.realisasi:
        return const RealisasiPage();
      case MenuDashboard.control:
        return const ControlPage();
      case MenuDashboard.chat:
        return role == AppRole.adminUtama
            ? const DaftarChatPage()
            : const ChatPage(
                judul: 'Chat Infokom',
                keterangan: 'Dinas Komunikasi dan Informatika',
              );
      case MenuDashboard.data:
        return const CrudPage();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profil = ref.watch(profilProvider).valueOrNull;
    final daerah = ref.watch(daerahProvider).valueOrNull;
    final role = profil?.role ?? AppRole.adminOpd;
    final lebar = layarLebar(context);

    final menungguDisposisi = role == AppRole.adminUtama
        ? ref.watch(jumlahMenungguDisposisiProvider)
        : 0;

    final daftar =
        MenuDashboard.values.where((m) => m.bolehDibuka(role)).toList();

    final aktif = daftar.contains(menu) ? menu : MenuDashboard.insight;
    final indeks = daftar.indexOf(aktif);

    final appBar = AppBar(
      titleSpacing: 14,
      toolbarHeight: 126, // +70% dari 74 px
      title: Row(
        children: [
          LogoDaerah(url: daerah?.logoUrl, tinggi: 100), // +50% dari 42 px
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  lebar ? aktif.judul : aktif.labelPendek,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  lingkup == LingkupDashboard.kabupaten
                      ? 'SELURUH KABUPATEN BULUKUMBA'
                      : (profil?.opdNama ?? 'OPD').toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    letterSpacing: 0.4,
                    color: Color(0xFFF3D08A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${profil?.namaLengkap ?? '-'} · ${role.label}'
                  '${role.hanyaBaca ? ' (hanya baca)' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        const TombolNotifikasi(),
        IconButton(
          tooltip: 'Keluar',
          onPressed: () => ref.read(profilProvider.notifier).logout(),
          icon: const Icon(Icons.logout),
        ),
        const SizedBox(width: 4),
      ],
    );

    // ---------- LAYAR LEBAR: rail di kiri ----------
    if (lebar) {
      return PemantauNotifikasi(
        anak: Scaffold(
        appBar: appBar,
        body: Row(
          children: [
            LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight),
                  child: IntrinsicHeight(
                    child: NavigationRail(
                      extended: MediaQuery.sizeOf(context).width >= 1280,
                      backgroundColor: Colors.white,
                      selectedIndex: indeks < 0 ? 0 : indeks,
                      onDestinationSelected: (i) => _buka(context, daftar[i]),
                      destinations: [
                        for (final m in daftar)
                          NavigationRailDestination(
                            icon: Badge(
                              isLabelVisible: m == MenuDashboard.control &&
                                  menungguDisposisi > 0,
                              label: Text('$menungguDisposisi'),
                              backgroundColor: AppTheme.merah,
                              child: Icon(m.ikon),
                            ),
                            selectedIcon: Icon(m.ikonAktif),
                            label: Text(m.labelPendek),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: _konten(aktif, role)),
          ],
        ),
        ),
      );
    }

    // ---------- PONSEL: navigasi bawah ----------
    return PemantauNotifikasi(
      anak: Scaffold(
      appBar: appBar,
      body: _konten(aktif, role),
      bottomNavigationBar: NavigationBar(
        selectedIndex: indeks < 0 ? 0 : indeks,
        onDestinationSelected: (i) => _buka(context, daftar[i]),
        destinations: [
          for (final m in daftar)
            NavigationDestination(
              icon: Badge(
                isLabelVisible:
                    m == MenuDashboard.control && menungguDisposisi > 0,
                label: Text('$menungguDisposisi'),
                backgroundColor: AppTheme.merah,
                child: Icon(m.ikon),
              ),
              selectedIcon: Icon(m.ikonAktif),
              label: m.labelPendek,
            ),
        ],
      ),
      ),
    );
  }
}
