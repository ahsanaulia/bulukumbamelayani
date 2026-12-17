// lib/features/dashboard/presentation/pages/master_pages.dart
//
// Lima halaman CRUD tabel master:
// Identitas Daerah · OPD · Jenis Laporan · Wilayah · Pekerjaan

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/ikon_laporan.dart';
import '../../../../shared/theme/app_theme.dart';
import '../providers/crud_providers.dart';
import '../widgets/crud_widgets.dart';
import '../widgets/monitor_widgets.dart';

// ============================================================================
// 1. IDENTITAS DAERAH
// ============================================================================
class DaerahPage extends ConsumerStatefulWidget {
  const DaerahPage({super.key});

  @override
  ConsumerState<DaerahPage> createState() => _DaerahPageState();
}

class _DaerahPageState extends ConsumerState<DaerahPage> {
  final _formKey = GlobalKey<FormState>();
  final _kabupaten = TextEditingController();
  final _aplikasi = TextEditingController();
  final _bupati = TextEditingController();
  final _panggilan = TextEditingController();
  final _wakil = TextEditingController();
  final _motto = TextEditingController();

  String? _logoUrl;
  String? _fotoBupati;
  String? _fotoWakil;
  String? _id;
  bool _terisi = false;

  @override
  void dispose() {
    _kabupaten.dispose();
    _aplikasi.dispose();
    _bupati.dispose();
    _panggilan.dispose();
    _wakil.dispose();
    _motto.dispose();
    super.dispose();
  }

  void _isiDariBaris(Map<String, dynamic> r) {
    if (_terisi) return;
    _terisi = true;
    _id = r['id'] as String?;
    _kabupaten.text = '${r['nama_kabupaten'] ?? ''}';
    _aplikasi.text = '${r['nama_aplikasi'] ?? ''}';
    _bupati.text = '${r['nama_bupati'] ?? ''}';
    _panggilan.text = '${r['panggilan_bupati'] ?? ''}';
    _wakil.text = '${r['nama_wakil_bupati'] ?? ''}';
    _motto.text = '${r['motto'] ?? ''}';
    _logoUrl = r['logo_url'] as String?;
    _fotoBupati = r['foto_bupati_url'] as String?;
    _fotoWakil = r['foto_wakil_url'] as String?;
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await ref.read(aksiCrudProvider.notifier).simpanDaerah({
      'nama_kabupaten': _kabupaten.text,
      'nama_aplikasi': _aplikasi.text,
      'nama_bupati': _bupati.text,
      'panggilan_bupati': _panggilan.text,
      'nama_wakil_bupati': _wakil.text,
      'motto': _motto.text,
      'logo_url': _logoUrl,
      'foto_bupati_url': _fotoBupati,
      'foto_wakil_url': _fotoWakil,
      'is_active': true,
    }, id: _id);

    if (!mounted) return;
    final e = ref.read(aksiCrudProvider).error;
    pesanCrud(
      context,
      ok ? 'Identitas daerah tersimpan.' : pesanCrudError(e ?? 'Gagal'),
      galat: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(daerahRowProvider);
    final sibuk = ref.watch(aksiCrudProvider).isLoading;

    return HalamanCrud(
      judul: 'Identitas Daerah',
      catatan: 'Dipakai pada splash, login, dan header beranda masyarakat.',
      anak: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(pesanCrudError(e))),
        data: (row) {
          if (row != null) _isiDariBaris(row);
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                PemilihGambar(
                  label: 'Logo kabupaten',
                  bucket: AppConstants.bucketMaster,
                  folder: 'daerah',
                  url: _logoUrl,
                  onUrl: (v) => setState(() => _logoUrl = v),
                  tinggi: 110,
                ),
                Isian(
                  ctrl: _kabupaten,
                  label: 'Nama kabupaten',
                  wajib: true,
                  ikon: Icons.account_balance,
                ),
                Isian(
                  ctrl: _aplikasi,
                  label: 'Nama aplikasi',
                  wajib: true,
                  ikon: Icons.apps,
                ),
                Isian(
                  ctrl: _motto,
                  label: 'Motto daerah',
                  ikon: Icons.format_quote,
                ),
                const Divider(height: 28),
                PemilihGambar(
                  label: 'Foto Bupati',
                  bucket: AppConstants.bucketMaster,
                  folder: 'bupati',
                  url: _fotoBupati,
                  onUrl: (v) => setState(() => _fotoBupati = v),
                ),
                Isian(
                  ctrl: _bupati,
                  label: 'Nama Bupati',
                  ikon: Icons.person_outline,
                ),
                Isian(
                  ctrl: _panggilan,
                  label: 'Panggilan akrab Bupati',
                  hint: 'mis. Pak Bupati',
                  ikon: Icons.badge_outlined,
                  bantuan: 'Dipakai pada judul "Pesan dari …" di beranda warga',
                ),
                const Divider(height: 28),
                PemilihGambar(
                  label: 'Foto Wakil Bupati',
                  bucket: AppConstants.bucketMaster,
                  folder: 'wakil',
                  url: _fotoWakil,
                  onUrl: (v) => setState(() => _fotoWakil = v),
                ),
                Isian(
                  ctrl: _wakil,
                  label: 'Nama Wakil Bupati',
                  ikon: Icons.person_outline,
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: sibuk ? null : _simpan,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(sibuk ? 'Menyimpan…' : 'Simpan identitas'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ============================================================================
// 2. ORGANISASI PERANGKAT DAERAH
// ============================================================================
const List<String> _jenisOpd = [
  'sekretariat',
  'dinas',
  'badan',
  'kantor',
  'kecamatan',
  'rumah_sakit',
  'puskesmas',
  'bumd',
  'lainnya',
];

class OpdPage extends ConsumerWidget {
  const OpdPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(opdRowsProvider);

    return HalamanCrud(
      judul: 'Organisasi Perangkat Daerah',
      catatan: 'Nonaktifkan OPD yang sudah tidak dipakai daripada menghapusnya.',
      labelTambah: 'Tambah OPD',
      onTambah: () => _formOpd(context, ref, null),
      anak: DaftarAsync<Map<String, dynamic>>(
        async: async,
        pesanKosong: 'Belum ada OPD.',
        onSegarkan: () async => ref.invalidate(opdRowsProvider),
        bangun: (list) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final r = list[i];
            final aktif = (r['is_active'] as bool?) ?? true;
            return KartuBaris(
              judul: '${r['nama']}',
              subjudul: [
                if (r['singkatan'] != null) '${r['singkatan']}',
                '${r['jenis']}'.replaceAll('_', ' '),
                if (r['kode'] != null) 'kode ${r['kode']}',
              ].join(' · '),
              keterangan: r['kepala'] == null ? null : 'Kepala: ${r['kepala']}',
              gambarUrl: r['logo_url'] as String?,
              ikon: Icons.apartment_outlined,
              warna: AppTheme.primerTerang,
              aktif: aktif,
              badge: (r['is_kominfo'] as bool?) == true
                  ? const BadgeKecil(teks: 'KOMINFO', warna: AppTheme.primer)
                  : null,
              onUbah: () => _formOpd(context, ref, r),
              onToggleAktif: (v) =>
                  ref.read(aksiCrudProvider.notifier).setAktif('opd', r['id'] as String, v),
            );
          },
        ),
      ),
    );
  }
}

Future<void> _formOpd(
  BuildContext context,
  WidgetRef ref,
  Map<String, dynamic>? awal,
) async {
  await showDialog<void>(
    context: context,
    builder: (_) => _FormOpd(awal: awal),
  );
}

class _FormOpd extends ConsumerStatefulWidget {
  const _FormOpd({this.awal});
  final Map<String, dynamic>? awal;

  @override
  ConsumerState<_FormOpd> createState() => _FormOpdState();
}

class _FormOpdState extends ConsumerState<_FormOpd> {
  final _formKey = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: '${widget.awal?['nama'] ?? ''}');
  late final _singkatan =
      TextEditingController(text: '${widget.awal?['singkatan'] ?? ''}');
  late final _kode = TextEditingController(text: '${widget.awal?['kode'] ?? ''}');
  late final _alamat =
      TextEditingController(text: '${widget.awal?['alamat'] ?? ''}');
  late final _telepon =
      TextEditingController(text: '${widget.awal?['telepon'] ?? ''}');
  late final _email = TextEditingController(text: '${widget.awal?['email'] ?? ''}');
  late final _kepala = TextEditingController(text: '${widget.awal?['kepala'] ?? ''}');
  late final _urutan =
      TextEditingController(text: '${widget.awal?['urutan'] ?? 0}');

  late String _jenis = '${widget.awal?['jenis'] ?? 'dinas'}';
  late bool _bisaDitag = (widget.awal?['bisa_ditag'] as bool?) ?? true;
  late String? _logo = widget.awal?['logo_url'] as String?;

  @override
  void dispose() {
    for (final c in [
      _nama,
      _singkatan,
      _kode,
      _alamat,
      _telepon,
      _email,
      _kepala,
      _urutan,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await ref.read(aksiCrudProvider.notifier).simpan('opd', {
      'nama': _nama.text,
      'singkatan': _singkatan.text,
      'kode': _kode.text,
      'jenis': _jenis,
      'alamat': _alamat.text,
      'telepon': _telepon.text,
      'email': _email.text,
      'kepala': _kepala.text,
      'logo_url': _logo,
      'bisa_ditag': _bisaDitag,
      'urutan': int.tryParse(_urutan.text) ?? 0,
    }, id: widget.awal?['id'] as String?);

    if (!mounted) return;
    final e = ref.read(aksiCrudProvider).error;
    if (ok) Navigator.of(context).pop();
    pesanCrud(
      context,
      ok ? 'OPD tersimpan.' : pesanCrudError(e ?? 'Gagal menyimpan'),
      galat: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sibuk = ref.watch(aksiCrudProvider).isLoading;

    return DialogForm(
      judul: widget.awal == null ? 'Tambah OPD' : 'Ubah OPD',
      sedangSimpan: sibuk,
      onSimpan: _simpan,
      isi: Form(
        key: _formKey,
        child: Column(
          children: [
            PemilihGambar(
              label: 'Logo OPD',
              bucket: AppConstants.bucketMaster,
              folder: 'opd',
              url: _logo,
              onUrl: (v) => setState(() => _logo = v),
              tinggi: 80,
            ),
            Isian(ctrl: _nama, label: 'Nama OPD', wajib: true),
            Isian(ctrl: _singkatan, label: 'Singkatan', hint: 'mis. Dinkes'),
            Isian(ctrl: _kode, label: 'Kode', hint: 'mis. DINKES'),
            DropdownButtonFormField<String>(
              key: ValueKey('jenis-$_jenis'),
              initialValue: _jenis,
              decoration: const InputDecoration(labelText: 'Jenis instansi'),
              items: [
                for (final j in _jenisOpd)
                  DropdownMenuItem(
                    value: j,
                    child: Text(j.replaceAll('_', ' ')),
                  ),
              ],
              onChanged: sibuk ? null : (v) => setState(() => _jenis = v ?? _jenis),
            ),
            const SizedBox(height: 12),
            Isian(ctrl: _kepala, label: 'Nama kepala OPD'),
            Isian(ctrl: _alamat, label: 'Alamat', baris: 2),
            Isian(ctrl: _telepon, label: 'Telepon', tipe: TextInputType.phone),
            Isian(
              ctrl: _email,
              label: 'Email',
              tipe: TextInputType.emailAddress,
            ),
            Isian(
              ctrl: _urutan,
              label: 'Urutan tampil',
              tipe: TextInputType.number,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _bisaDitag,
              onChanged: sibuk ? null : (v) => setState(() => _bisaDitag = v),
              title: const Text('Dapat di-tag warga sebagai OPD pendukung'),
              subtitle: const Text(
                'Muncul pada daftar "OPD tambahan" saat warga membuat aduan',
                style: TextStyle(fontSize: 11.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// 3. JENIS LAPORAN
// ============================================================================
class JenisLaporanPage extends ConsumerWidget {
  const JenisLaporanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(jenisLaporanRowsProvider);

    return HalamanCrud(
      judul: 'Jenis Laporan',
      catatan: 'Menu aduan di beranda warga, dikelompokkan menurut OPD.',
      labelTambah: 'Tambah jenis',
      onTambah: () => showDialog<void>(
        context: context,
        builder: (_) => const _FormJenis(),
      ),
      anak: DaftarAsync<Map<String, dynamic>>(
        async: async,
        pesanKosong: 'Belum ada jenis laporan.',
        onSegarkan: () async => ref.invalidate(jenisLaporanRowsProvider),
        bangun: (list) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final r = list[i];
            final opd = r['opd'];
            final warna = AppTheme.dariHex(r['warna'] as String?);
            return KartuBaris(
              judul: '${r['nama']}',
              subjudul: opd is Map ? '${opd['nama']}' : null,
              keterangan: 'SLA darurat ${r['sla_darurat_jam']} j · '
                  'penting ${r['sla_penting_jam']} j · '
                  'umum ${r['sla_umum_jam']} j',
              gambarUrl: r['icon_url'] as String?,
              ikon: ikonJenisLaporan('${r['nama']}'),
              warna: warna,
              aktif: (r['is_active'] as bool?) ?? true,
              onUbah: () => showDialog<void>(
                context: context,
                builder: (_) => _FormJenis(awal: r),
              ),
              onToggleAktif: (v) => ref
                  .read(aksiCrudProvider.notifier)
                  .setAktif('jenis_laporan', r['id'] as String, v),
            );
          },
        ),
      ),
    );
  }
}

class _FormJenis extends ConsumerStatefulWidget {
  const _FormJenis({this.awal});
  final Map<String, dynamic>? awal;

  @override
  ConsumerState<_FormJenis> createState() => _FormJenisState();
}

class _FormJenisState extends ConsumerState<_FormJenis> {
  final _formKey = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: '${widget.awal?['nama'] ?? ''}');
  late final _deskripsi =
      TextEditingController(text: '${widget.awal?['deskripsi'] ?? ''}');
  late final _darurat = TextEditingController(
    text: '${widget.awal?['sla_darurat_jam'] ?? 24}',
  );
  late final _penting = TextEditingController(
    text: '${widget.awal?['sla_penting_jam'] ?? 72}',
  );
  late final _umum = TextEditingController(
    text: '${widget.awal?['sla_umum_jam'] ?? 168}',
  );
  late final _urutan =
      TextEditingController(text: '${widget.awal?['urutan'] ?? 0}');

  late String? _opdId = widget.awal?['opd_id'] as String?;
  late String _warna = '${widget.awal?['warna'] ?? '#0B4F8F'}';
  late String? _ikon = widget.awal?['icon_url'] as String?;

  static const List<String> _pilihanWarna = [
    '#0B4F8F',
    '#1877C7',
    '#EFA80B',
    '#1E7A46',
    '#6A3FA0',
    '#0E8C8C',
    '#D1495B',
    '#7A5C1E',
  ];

  @override
  void dispose() {
    for (final c in [_nama, _deskripsi, _darurat, _penting, _umum, _urutan]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    if (_opdId == null) {
      pesanCrud(context, 'OPD penanggung jawab wajib dipilih.', galat: true);
      return;
    }

    final ok = await ref.read(aksiCrudProvider.notifier).simpan('jenis_laporan', {
      'nama': _nama.text,
      'deskripsi': _deskripsi.text,
      'opd_id': _opdId,
      'warna': _warna,
      'icon_url': _ikon,
      'sla_darurat_jam': int.tryParse(_darurat.text) ?? 24,
      'sla_penting_jam': int.tryParse(_penting.text) ?? 72,
      'sla_umum_jam': int.tryParse(_umum.text) ?? 168,
      'urutan': int.tryParse(_urutan.text) ?? 0,
    }, id: widget.awal?['id'] as String?);

    if (!mounted) return;
    final e = ref.read(aksiCrudProvider).error;
    if (ok) Navigator.of(context).pop();
    pesanCrud(
      context,
      ok ? 'Jenis laporan tersimpan.' : pesanCrudError(e ?? 'Gagal'),
      galat: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sibuk = ref.watch(aksiCrudProvider).isLoading;
    final opdList = ref.watch(opdRowsProvider).valueOrNull ?? const [];

    return DialogForm(
      judul: widget.awal == null ? 'Tambah jenis laporan' : 'Ubah jenis laporan',
      sedangSimpan: sibuk,
      onSimpan: _simpan,
      isi: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Isian(ctrl: _nama, label: 'Nama jenis laporan', wajib: true),
            Isian(ctrl: _deskripsi, label: 'Deskripsi singkat', baris: 2),
            DropdownButtonFormField<String>(
              key: ValueKey('opd-$_opdId'),
              initialValue: _opdId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'OPD penanggung jawab *',
                prefixIcon: Icon(Icons.apartment_outlined),
              ),
              items: [
                for (final o in opdList)
                  DropdownMenuItem(
                    value: o['id'] as String,
                    child: Text('${o['nama']}', overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: sibuk ? null : (v) => setState(() => _opdId = v),
            ),
            const SizedBox(height: 14),
            const Text(
              'Warna menu',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final w in _pilihanWarna)
                  InkWell(
                    onTap: sibuk ? null : () => setState(() => _warna = w),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppTheme.dariHex(w),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _warna == w
                              ? AppTheme.teks
                              : Colors.transparent,
                          width: 2.4,
                        ),
                      ),
                      child: _warna == w
                          ? const Icon(
                              Icons.check,
                              size: 18,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            PemilihGambar(
              label: 'Ikon menu (opsional)',
              bucket: AppConstants.bucketMaster,
              folder: 'ikon',
              url: _ikon,
              onUrl: (v) => setState(() => _ikon = v),
              tinggi: 70,
            ),
            const Text(
              'Target penyelesaian (jam)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Isian(
                    ctrl: _darurat,
                    label: 'Darurat',
                    tipe: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Isian(
                    ctrl: _penting,
                    label: 'Penting',
                    tipe: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Isian(
                    ctrl: _umum,
                    label: 'Umum',
                    tipe: TextInputType.number,
                  ),
                ),
              ],
            ),
            Isian(
              ctrl: _urutan,
              label: 'Urutan tampil',
              tipe: TextInputType.number,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// 4. WILAYAH — kecamatan & desa/kelurahan
// ============================================================================
class WilayahPage extends ConsumerStatefulWidget {
  const WilayahPage({super.key});

  @override
  ConsumerState<WilayahPage> createState() => _WilayahPageState();
}

class _WilayahPageState extends ConsumerState<WilayahPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 2, vsync: this);
  String? _kecamatanFilter;

  @override
  void initState() {
    super.initState();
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
    final kecamatan = ref.watch(kecamatanRowsProvider);
    final desa = ref.watch(desaRowsProvider(_kecamatanFilter));

    return Scaffold(
      backgroundColor: AppTheme.latar,
      appBar: AppBar(
        title: const Text('Wilayah'),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Kecamatan'),
            Tab(text: 'Desa / Kelurahan'),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => _tab.index == 0
              ? const _FormWilayah(kecamatan: true)
              : _FormWilayah(kecamatan: false, kecamatanAwal: _kecamatanFilter),
        ),
        icon: const Icon(Icons.add),
        label: Text(_tab.index == 0 ? 'Tambah kecamatan' : 'Tambah desa'),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          DaftarAsync<Map<String, dynamic>>(
            async: kecamatan,
            pesanKosong: 'Belum ada kecamatan.',
            onSegarkan: () async => ref.invalidate(kecamatanRowsProvider),
            bangun: (list) => ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final r = list[i];
                return KartuBaris(
                  judul: '${r['nama']}',
                  subjudul: r['kode'] == null ? null : 'Kode ${r['kode']}',
                  ikon: Icons.map_outlined,
                  warna: AppTheme.emasTua,
                  aktif: (r['is_active'] as bool?) ?? true,
                  onUbah: () => showDialog<void>(
                    context: context,
                    builder: (_) => _FormWilayah(kecamatan: true, awal: r),
                  ),
                  onToggleAktif: (v) => ref
                      .read(aksiCrudProvider.notifier)
                      .setAktif('kecamatan', r['id'] as String, v),
                );
              },
            ),
          ),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: DropdownButtonFormField<String?>(
                  key: ValueKey('filter-kec-$_kecamatanFilter'),
                  initialValue: _kecamatanFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Saring menurut kecamatan',
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Semua kecamatan'),
                    ),
                    for (final k in kecamatan.valueOrNull ?? const [])
                      DropdownMenuItem<String?>(
                        value: k['id'] as String,
                        child: Text('${k['nama']}'),
                      ),
                  ],
                  onChanged: (v) => setState(() => _kecamatanFilter = v),
                ),
              ),
              Expanded(
                child: DaftarAsync<Map<String, dynamic>>(
                  async: desa,
                  pesanKosong: 'Belum ada desa/kelurahan.',
                  onSegarkan: () async =>
                      ref.invalidate(desaRowsProvider(_kecamatanFilter)),
                  bangun: (list) => ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final r = list[i];
                      final kec = r['kecamatan'];
                      return KartuBaris(
                        judul: '${r['jenis'] == 'kelurahan' ? 'Kel.' : 'Desa'} '
                            '${r['nama']}',
                        subjudul: kec is Map ? 'Kec. ${kec['nama']}' : null,
                        ikon: Icons.holiday_village_outlined,
                        warna: AppTheme.hijau,
                        aktif: (r['is_active'] as bool?) ?? true,
                        onUbah: () => showDialog<void>(
                          context: context,
                          builder: (_) =>
                              _FormWilayah(kecamatan: false, awal: r),
                        ),
                        onToggleAktif: (v) => ref
                            .read(aksiCrudProvider.notifier)
                            .setAktif('desa', r['id'] as String, v),
                      );
                    },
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

class _FormWilayah extends ConsumerStatefulWidget {
  const _FormWilayah({
    required this.kecamatan,
    this.awal,
    this.kecamatanAwal,
  });

  final bool kecamatan;
  final Map<String, dynamic>? awal;
  final String? kecamatanAwal;

  @override
  ConsumerState<_FormWilayah> createState() => _FormWilayahState();
}

class _FormWilayahState extends ConsumerState<_FormWilayah> {
  final _formKey = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: '${widget.awal?['nama'] ?? ''}');
  late final _kode = TextEditingController(text: '${widget.awal?['kode'] ?? ''}');

  late String? _kecamatanId =
      (widget.awal?['kecamatan_id'] as String?) ?? widget.kecamatanAwal;
  late String _jenis = '${widget.awal?['jenis'] ?? 'desa'}';

  @override
  void dispose() {
    _nama.dispose();
    _kode.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    if (!widget.kecamatan && _kecamatanId == null) {
      pesanCrud(context, 'Kecamatan wajib dipilih.', galat: true);
      return;
    }

    final ok = await ref.read(aksiCrudProvider.notifier).simpan(
          widget.kecamatan ? 'kecamatan' : 'desa',
          widget.kecamatan
              ? {'nama': _nama.text, 'kode': _kode.text}
              : {
                  'nama': _nama.text,
                  'kode': _kode.text,
                  'jenis': _jenis,
                  'kecamatan_id': _kecamatanId,
                },
          id: widget.awal?['id'] as String?,
        );

    if (!mounted) return;
    final e = ref.read(aksiCrudProvider).error;
    if (ok) Navigator.of(context).pop();
    pesanCrud(
      context,
      ok ? 'Wilayah tersimpan.' : pesanCrudError(e ?? 'Gagal'),
      galat: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sibuk = ref.watch(aksiCrudProvider).isLoading;
    final kecList = ref.watch(kecamatanRowsProvider).valueOrNull ?? const [];

    return DialogForm(
      judul: widget.kecamatan ? 'Kecamatan' : 'Desa / Kelurahan',
      sedangSimpan: sibuk,
      onSimpan: _simpan,
      lebarMaks: 440,
      isi: Form(
        key: _formKey,
        child: Column(
          children: [
            if (!widget.kecamatan) ...[
              DropdownButtonFormField<String>(
                key: ValueKey('kec-$_kecamatanId'),
                initialValue: _kecamatanId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Kecamatan *'),
                items: [
                  for (final k in kecList)
                    DropdownMenuItem(
                      value: k['id'] as String,
                      child: Text('${k['nama']}'),
                    ),
                ],
                onChanged:
                    sibuk ? null : (v) => setState(() => _kecamatanId = v),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey('jenis-$_jenis'),
                initialValue: _jenis,
                decoration: const InputDecoration(labelText: 'Jenis'),
                items: const [
                  DropdownMenuItem(value: 'desa', child: Text('Desa')),
                  DropdownMenuItem(
                    value: 'kelurahan',
                    child: Text('Kelurahan'),
                  ),
                ],
                onChanged:
                    sibuk ? null : (v) => setState(() => _jenis = v ?? _jenis),
              ),
              const SizedBox(height: 12),
            ],
            Isian(ctrl: _nama, label: 'Nama', wajib: true),
            Isian(ctrl: _kode, label: 'Kode wilayah', hint: 'mis. 73.02.01'),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// 5. PEKERJAAN
// ============================================================================
class PekerjaanPage extends ConsumerWidget {
  const PekerjaanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(pekerjaanRowsProvider);

    return HalamanCrud(
      judul: 'Pekerjaan',
      catatan: 'Pilihan pekerjaan saat warga mendaftar, juga dipakai untuk '
          'menargetkan ucapan Bupati.',
      labelTambah: 'Tambah pekerjaan',
      onTambah: () => showDialog<void>(
        context: context,
        builder: (_) => const _FormPekerjaan(),
      ),
      anak: DaftarAsync<Map<String, dynamic>>(
        async: async,
        pesanKosong: 'Belum ada data pekerjaan.',
        onSegarkan: () async => ref.invalidate(pekerjaanRowsProvider),
        bangun: (list) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final r = list[i];
            return KartuBaris(
              judul: '${r['nama']}',
              subjudul: 'Urutan ${r['urutan']}',
              ikon: Icons.work_outline,
              warna: AppTheme.hijau,
              aktif: (r['is_active'] as bool?) ?? true,
              onUbah: () => showDialog<void>(
                context: context,
                builder: (_) => _FormPekerjaan(awal: r),
              ),
              onToggleAktif: (v) => ref
                  .read(aksiCrudProvider.notifier)
                  .setAktif('pekerjaan', r['id'] as String, v),
              onHapus: () async {
                if (!await konfirmasiHapus(context, '${r['nama']}')) return;
                await ref
                    .read(aksiCrudProvider.notifier)
                    .hapus('pekerjaan', r['id'] as String);
              },
            );
          },
        ),
      ),
    );
  }
}

class _FormPekerjaan extends ConsumerStatefulWidget {
  const _FormPekerjaan({this.awal});
  final Map<String, dynamic>? awal;

  @override
  ConsumerState<_FormPekerjaan> createState() => _FormPekerjaanState();
}

class _FormPekerjaanState extends ConsumerState<_FormPekerjaan> {
  final _formKey = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: '${widget.awal?['nama'] ?? ''}');
  late final _urutan =
      TextEditingController(text: '${widget.awal?['urutan'] ?? 0}');

  @override
  void dispose() {
    _nama.dispose();
    _urutan.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await ref.read(aksiCrudProvider.notifier).simpan('pekerjaan', {
      'nama': _nama.text,
      'urutan': int.tryParse(_urutan.text) ?? 0,
    }, id: widget.awal?['id'] as String?);

    if (!mounted) return;
    final e = ref.read(aksiCrudProvider).error;
    if (ok) Navigator.of(context).pop();
    pesanCrud(
      context,
      ok ? 'Pekerjaan tersimpan.' : pesanCrudError(e ?? 'Gagal'),
      galat: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sibuk = ref.watch(aksiCrudProvider).isLoading;

    return DialogForm(
      judul: widget.awal == null ? 'Tambah pekerjaan' : 'Ubah pekerjaan',
      sedangSimpan: sibuk,
      onSimpan: _simpan,
      lebarMaks: 420,
      isi: Form(
        key: _formKey,
        child: Column(
          children: [
            Isian(ctrl: _nama, label: 'Nama pekerjaan', wajib: true),
            Isian(
              ctrl: _urutan,
              label: 'Urutan tampil',
              tipe: TextInputType.number,
            ),
          ],
        ),
      ),
    );
  }
}
