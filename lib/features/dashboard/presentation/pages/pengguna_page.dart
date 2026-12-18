// lib/features/dashboard/presentation/pages/pengguna_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../auth/domain/entities/app_role.dart';
import '../../../auth/domain/entities/profil.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../master/presentation/providers/master_providers.dart';
import '../providers/pengguna_providers.dart';
import '../widgets/monitor_widgets.dart';

class PenggunaPage extends ConsumerStatefulWidget {
  const PenggunaPage({super.key, this.tabAwal = 0});

  /// 0 = akun internal, 1 = verifikasi masyarakat
  final int tabAwal;

  @override
  ConsumerState<PenggunaPage> createState() => _PenggunaPageState();
}

class _PenggunaPageState extends ConsumerState<PenggunaPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    final akuAdminUtama = ref.read(roleProvider) == AppRole.adminUtama;
    _tab = TabController(
      length: akuAdminUtama ? 3 : 2,
      vsync: this,
      initialIndex: widget.tabAwal,
    );
    _tab.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(roleProvider);

    if (role != AppRole.adminUtama && role != AppRole.adminOpd) {
      return const PesanKosongMonitor(
        ikon: Icons.lock_outline,
        judul: 'Tidak tersedia',
        catatan: 'Pengelolaan akun hanya untuk admin KOMINFO dan admin OPD.',
      );
    }

    final akuAdminUtama = role == AppRole.adminUtama;

    return Scaffold(
      backgroundColor: AppTheme.latar,
      appBar: AppBar(
        title: const Text('Pengguna & Role'),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          isScrollable: akuAdminUtama,
          tabs: [
            const Tab(text: 'Akun Internal'),
            const Tab(text: 'Verifikasi Masyarakat'),
            if (akuAdminUtama) const Tab(text: 'Permohonan Pegawai'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          const _TabInternal(),
          const _TabMasyarakat(),
          if (akuAdminUtama) const _TabPermohonanPegawai(),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: _tab.index != 0
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _bukaFormAkun(context, ref),
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Tambah akun'),
            ),
    );
  }
}

// ============================================================
// TAB 1 — AKUN INTERNAL
// ============================================================
class _TabInternal extends ConsumerWidget {
  const _TabInternal();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(penggunaInternalProvider);
    final list = ref.watch(penggunaInternalTersaringProvider);
    final opdList = ref.watch(opdListProvider).valueOrNull ?? const [];
    final roleFilter = ref.watch(filterRolePenggunaProvider);
    final opdFilter = ref.watch(filterOpdPenggunaProvider);
    final akuAdminUtama = ref.watch(roleProvider) == AppRole.adminUtama;

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(penggunaInternalProvider),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
        children: [
          const Text(
            'Akun admin OPD dan pegawai dibuat di sini. OPD tidak dapat '
            'membuat akun admin sendiri.',
            style: TextStyle(fontSize: 12.5, color: AppTheme.teksLembut),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ChoiceChip(
                  label: const Text('Semua peran'),
                  selected: roleFilter == null,
                  onSelected: (_) =>
                      ref.read(filterRolePenggunaProvider.notifier).state = null,
                ),
                const SizedBox(width: 8),
                for (final r in const [
                  AppRole.adminUtama,
                  AppRole.bupati,
                  AppRole.adminOpd,
                  AppRole.pegawaiOpd,
                ]) ...[
                  ChoiceChip(
                    label: Text(r.label),
                    selected: roleFilter == r,
                    onSelected: (_) =>
                        ref.read(filterRolePenggunaProvider.notifier).state = r,
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          if (akuAdminUtama && opdList.isNotEmpty) ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<String?>(
              key: ValueKey('filter-opd-$opdFilter'),
              initialValue: opdFilter,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Saring menurut OPD',
                prefixIcon: Icon(Icons.apartment_outlined),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Semua OPD'),
                ),
                for (final o in opdList)
                  DropdownMenuItem<String?>(
                    value: o.id,
                    child: Text(o.nama, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) =>
                  ref.read(filterOpdPenggunaProvider.notifier).state = v,
            ),
          ],
          const SizedBox(height: 14),
          async.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 50),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => PesanKosongMonitor(
              ikon: Icons.error_outline,
              judul: 'Gagal memuat pengguna',
              catatan: pesanPenggunaError(e),
            ),
            data: (_) {
              if (list.isEmpty) {
                return const PesanKosongMonitor(
                  ikon: Icons.group_outlined,
                  judul: 'Belum ada akun',
                  catatan: 'Tekan "Tambah akun" untuk membuat admin OPD '
                      'atau pegawai.',
                );
              }
              return Column(
                children: [
                  for (final p in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _KartuPengguna(profil: p),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _KartuPengguna extends ConsumerWidget {
  const _KartuPengguna({required this.profil});

  final Profil profil;

  Color get _warnaRole {
    switch (profil.role) {
      case AppRole.adminUtama:
        return AppTheme.primer;
      case AppRole.bupati:
        return AppTheme.emasTua;
      case AppRole.adminOpd:
        return AppTheme.ungu;
      case AppRole.pegawaiOpd:
        return AppTheme.hijau;
      case AppRole.masyarakat:
        return AppTheme.teksLembut;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final akuAdminUtama = ref.watch(roleProvider) == AppRole.adminUtama;
    final akuSendiri = ref.watch(profilProvider).valueOrNull?.id == profil.id;
    final bolehKelola = akuAdminUtama ||
        (profil.role == AppRole.pegawaiOpd &&
            profil.opdId == ref.watch(opdIdProvider));

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppTheme.kartu,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.bayangan,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: _warnaRole.withAlpha(30),
            backgroundImage: profil.avatarUrl == null
                ? null
                : NetworkImage(profil.avatarUrl!),
            child: profil.avatarUrl != null
                ? null
                : Text(
                    profil.inisial,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _warnaRole,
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
                    Expanded(
                      child: Text(
                        profil.namaLengkap,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.teks,
                        ),
                      ),
                    ),
                    if (!profil.isActive)
                      const BadgeKecil(
                        teks: 'NONAKTIF',
                        warna: AppTheme.merah,
                        padat: true,
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    BadgeKecil(teks: profil.role.label, warna: _warnaRole),
                    if (profil.opdSingkatan != null)
                      BadgeKecil(
                        teks: profil.opdSingkatan!,
                        warna: AppTheme.primerTerang,
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  [
                    if (profil.email != null) profil.email!,
                    if (profil.nip != null) 'NIP ${profil.nip}',
                    if (profil.jabatan != null) profil.jabatan!,
                  ].join(' · '),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.teksLembut,
                  ),
                ),
              ],
            ),
          ),
          if (bolehKelola)
            PopupMenuButton<String>(
              tooltip: 'Kelola akun',
              onSelected: (nilai) async {
                switch (nilai) {
                  case 'sandi':
                    await _dialogGantiSandi(context, ref, profil);
                  case 'aktif':
                    await ref
                        .read(aksiPenggunaProvider.notifier)
                        .setStatus(profil.id, !profil.isActive);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'sandi',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.key_outlined),
                    title: Text('Ganti kata sandi'),
                  ),
                ),
                if (!akuSendiri)
                  PopupMenuItem(
                    value: 'aktif',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        profil.isActive
                            ? Icons.person_off_outlined
                            : Icons.person_outline,
                      ),
                      title: Text(
                        profil.isActive ? 'Nonaktifkan' : 'Aktifkan',
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

// ============================================================
// TAB 2 — VERIFIKASI MASYARAKAT
// ============================================================
class _TabMasyarakat extends ConsumerWidget {
  const _TabMasyarakat();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(penggunaMasyarakatProvider);
    final hanyaBelum = ref.watch(hanyaBelumVerifikasiWargaProvider);

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(penggunaMasyarakatProvider),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'Cari nama atau NIK',
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
            onSubmitted: (v) =>
                ref.read(cariMasyarakatProvider.notifier).state = v,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              FilterChip(
                label: const Text('Belum diverifikasi'),
                selected: hanyaBelum,
                selectedColor: AppTheme.emasMuda,
                onSelected: (v) => ref
                    .read(hanyaBelumVerifikasiWargaProvider.notifier)
                    .state = v,
              ),
            ],
          ),
          const SizedBox(height: 14),
          async.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 50),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => PesanKosongMonitor(
              ikon: Icons.error_outline,
              judul: 'Gagal memuat data warga',
              catatan: pesanPenggunaError(e),
            ),
            data: (list) {
              if (list.isEmpty) {
                return const PesanKosongMonitor(
                  ikon: Icons.how_to_reg_outlined,
                  judul: 'Tidak ada data',
                  catatan: 'Tidak ada akun masyarakat yang cocok.',
                );
              }
              return Column(
                children: [
                  for (final p in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _KartuWargaVerifikasi(profil: p),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _KartuWargaVerifikasi extends ConsumerWidget {
  const _KartuWargaVerifikasi({required this.profil});

  final Profil profil;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sedang = ref.watch(aksiPenggunaProvider).isLoading;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppTheme.kartu,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.bayangan,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppTheme.primerMuda,
            backgroundImage: profil.avatarUrl == null
                ? null
                : NetworkImage(profil.avatarUrl!),
            child: profil.avatarUrl != null
                ? null
                : Text(
                    profil.inisial,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primer,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profil.namaLengkap,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.teks,
                  ),
                ),
                Text(
                  'NIK ${profil.nik ?? '-'} · ${profil.alamatRingkas}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.teksLembut,
                  ),
                ),
                Text(
                  '${profil.pekerjaanTampil}'
                  '${profil.tanggalLahir == null ? '' : ' · lahir ${tanggalIndo(profil.tanggalLahir)}'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.teksLembut,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: profil.isVerified,
            onChanged: sedang
                ? null
                : (v) => ref
                    .read(aksiPenggunaProvider.notifier)
                    .setVerifikasi(profil.id, v),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// TAB 3 — PERMOHONAN PEGAWAI (pendaftaran mandiri via Google)
// ============================================================
class _TabPermohonanPegawai extends ConsumerWidget {
  const _TabPermohonanPegawai();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(permohonanPegawaiProvider);

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(permohonanPegawaiProvider),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          const Text(
            'Akun yang mendaftar sendiri lewat tombol "Daftar sebagai '
            'Pegawai OPD" di aplikasi. Pilih OPD lalu Setujui, atau Tolak '
            'bila bukan pegawai sah.',
            style: TextStyle(fontSize: 12.5, color: AppTheme.teksLembut),
          ),
          const SizedBox(height: 14),
          async.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 50),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => PesanKosongMonitor(
              ikon: Icons.error_outline,
              judul: 'Gagal memuat data',
              catatan: pesanPenggunaError(e),
            ),
            data: (list) {
              if (list.isEmpty) {
                return const PesanKosongMonitor(
                  ikon: Icons.how_to_reg_outlined,
                  judul: 'Tidak ada permohonan',
                  catatan: 'Belum ada pendaftaran pegawai yang menunggu.',
                );
              }
              return Column(
                children: [
                  for (final p in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _KartuPermohonanPegawai(profil: p),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _KartuPermohonanPegawai extends ConsumerStatefulWidget {
  const _KartuPermohonanPegawai({required this.profil});
  final Profil profil;

  @override
  ConsumerState<_KartuPermohonanPegawai> createState() =>
      _KartuPermohonanPegawaiState();
}

class _KartuPermohonanPegawaiState
    extends ConsumerState<_KartuPermohonanPegawai> {
  String? _opdId;
  final _jabatanCtrl = TextEditingController();

  @override
  void dispose() {
    _jabatanCtrl.dispose();
    super.dispose();
  }

  Future<void> _setujui() async {
    if (_opdId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih OPD dulu.')),
      );
      return;
    }
    final ok = await ref.read(aksiPenggunaProvider.notifier).setujuiPegawai(
          userId: widget.profil.id,
          opdId: _opdId!,
          jabatan: _jabatanCtrl.text,
        );
    if (!mounted) return;
    final err = ref.read(aksiPenggunaProvider).error;
    if (!ok && err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesanPenggunaError(err))),
      );
    }
  }

  Future<void> _tolak() async {
    final ok =
        await ref.read(aksiPenggunaProvider.notifier).tolakPegawai(widget.profil.id);
    if (!mounted) return;
    final err = ref.read(aksiPenggunaProvider).error;
    if (!ok && err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesanPenggunaError(err))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sedang = ref.watch(aksiPenggunaProvider).isLoading;
    final opdList = ref.watch(opdListProvider).valueOrNull ?? const [];
    final profil = widget.profil;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppTheme.kartu,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.bayangan,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppTheme.primerMuda,
                backgroundImage: profil.avatarUrl == null
                    ? null
                    : NetworkImage(profil.avatarUrl!),
                child: profil.avatarUrl != null
                    ? null
                    : Text(profil.inisial,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primer)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profil.namaLengkap,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.teks,
                      ),
                    ),
                    Text(
                      profil.email ?? '-',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11.5, color: AppTheme.teksLembut),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _opdId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'OPD *',
              isDense: true,
            ),
            items: [
              for (final o in opdList)
                DropdownMenuItem(value: o.id, child: Text(o.nama)),
            ],
            onChanged: sedang ? null : (v) => setState(() => _opdId = v),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _jabatanCtrl,
            enabled: !sedang,
            decoration: const InputDecoration(
              labelText: 'Jabatan (opsional)',
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: sedang ? null : _tolak,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.merah,
                    side: const BorderSide(color: AppTheme.merah),
                  ),
                  child: const Text('Tolak'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: sedang ? null : _setujui,
                  child: sedang
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Setujui'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// DIALOG: TAMBAH AKUN
// ============================================================
Future<void> _bukaFormAkun(BuildContext context, WidgetRef ref) async {
  await showDialog<void>(
    context: context,
    builder: (_) => const Dialog(child: _FormAkun()),
  );
}

class _FormAkun extends ConsumerStatefulWidget {
  const _FormAkun();

  @override
  ConsumerState<_FormAkun> createState() => _FormAkunState();
}

class _FormAkunState extends ConsumerState<_FormAkun> {
  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _sandi = TextEditingController();
  final _nip = TextEditingController();
  final _jabatan = TextEditingController();
  final _hp = TextEditingController();

  AppRole _role = AppRole.adminOpd;
  String? _opdId;

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _sandi.dispose();
    _nip.dispose();
    _jabatan.dispose();
    _hp.dispose();
    super.dispose();
  }

  bool get _perluOpd =>
      _role == AppRole.adminOpd || _role == AppRole.pegawaiOpd;

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    if (_perluOpd && _opdId == null) {
      _pesan('OPD wajib dipilih.');
      return;
    }

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final ok = await ref.read(aksiPenggunaProvider.notifier).buatAkun(
          role: _role,
          email: _email.text,
          password: _sandi.text,
          nama: _nama.text,
          opdId: _perluOpd ? _opdId : null,
          nip: _nip.text,
          jabatan: _jabatan.text,
          noHp: _hp.text,
        );

    if (!mounted) return;
    if (!ok) {
      final e = ref.read(aksiPenggunaProvider).error;
      _pesan(e == null ? 'Gagal membuat akun.' : pesanPenggunaError(e));
      return;
    }

    navigator.pop();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.hijau,
        content: Text('Akun ${_nama.text.trim()} berhasil dibuat.'),
      ),
    );
  }

  void _pesan(String teks) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(teks), backgroundColor: AppTheme.merah),
      );

  @override
  Widget build(BuildContext context) {
    final akuAdminUtama = ref.watch(roleProvider) == AppRole.adminUtama;
    final opdList = ref.watch(opdListProvider).valueOrNull ?? const [];
    final sedang = ref.watch(aksiPenggunaProvider).isLoading;

    final peranTersedia = akuAdminUtama
        ? const [
            AppRole.adminOpd,
            AppRole.pegawaiOpd,
            AppRole.adminUtama,
            AppRole.bupati,
          ]
        : const [AppRole.pegawaiOpd];

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480, maxHeight: 640),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppBar(
            title: const Text('Tambah akun'),
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                onPressed: sedang ? null : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<AppRole>(
                      key: ValueKey('role-$_role'),
                      initialValue: _role,
                      decoration: const InputDecoration(
                        labelText: 'Peran akun',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      items: [
                        for (final r in peranTersedia)
                          DropdownMenuItem(value: r, child: Text(r.label)),
                      ],
                      onChanged: sedang
                          ? null
                          : (v) => setState(() => _role = v ?? _role),
                    ),
                    const SizedBox(height: 12),
                    if (_perluOpd) ...[
                      DropdownButtonFormField<String>(
                        key: ValueKey('opd-$_opdId'),
                        initialValue: _opdId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'OPD *',
                          prefixIcon: Icon(Icons.apartment_outlined),
                        ),
                        items: [
                          for (final o in opdList)
                            DropdownMenuItem(
                              value: o.id,
                              child: Text(
                                o.nama,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: sedang
                            ? null
                            : (v) => setState(() => _opdId = v),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _nama,
                      enabled: !sedang,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nama lengkap *',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) => (v ?? '').trim().length < 3
                          ? 'Nama minimal 3 karakter'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _email,
                      enabled: !sedang,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email dinas *',
                        hintText: 'nama@bulukumbakab.go.id',
                        prefixIcon: Icon(Icons.alternate_email),
                      ),
                      validator: (v) {
                        final e = (v ?? '').trim();
                        if (!e.contains('@') || !e.contains('.')) {
                          return 'Format email tidak valid';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _sandi,
                      enabled: !sedang,
                      decoration: const InputDecoration(
                        labelText: 'Kata sandi awal *',
                        prefixIcon: Icon(Icons.lock_outline),
                        helperText: 'Diberikan ke pengguna untuk login pertama',
                      ),
                      validator: (v) => (v ?? '').length < 6
                          ? 'Kata sandi minimal 6 karakter'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nip,
                      enabled: !sedang,
                      decoration: const InputDecoration(
                        labelText: 'NIP (opsional)',
                        prefixIcon: Icon(Icons.numbers),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _jabatan,
                      enabled: !sedang,
                      decoration: const InputDecoration(
                        labelText: 'Jabatan (opsional)',
                        prefixIcon: Icon(Icons.work_outline),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _hp,
                      enabled: !sedang,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Nomor HP (opsional)',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: sedang ? null : _simpan,
                      icon: sedang
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check),
                      label: Text(sedang ? 'Menyimpan…' : 'Buat akun'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// DIALOG: GANTI KATA SANDI
// ============================================================
Future<void> _dialogGantiSandi(
  BuildContext context,
  WidgetRef ref,
  Profil profil,
) async {
  final ctrl = TextEditingController();
  final sandi = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Kata sandi baru — ${profil.namaLengkap}'),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        decoration: const InputDecoration(
          hintText: 'Minimal 6 karakter',
          prefixIcon: Icon(Icons.lock_outline),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(ctrl.text),
          child: const Text('Simpan'),
        ),
      ],
    ),
  );

  if (sandi == null || sandi.length < 6) return;
  final ok = await ref
      .read(aksiPenggunaProvider.notifier)
      .ubahPassword(profil.id, sandi);

  if (!context.mounted) return;
  final e = ref.read(aksiPenggunaProvider).error;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      backgroundColor: ok ? AppTheme.hijau : AppTheme.merah,
      content: Text(
        ok
            ? 'Kata sandi ${profil.namaLengkap} diperbarui.'
            : (e == null ? 'Gagal mengubah kata sandi.' : pesanPenggunaError(e)),
      ),
    ),
  );
}
