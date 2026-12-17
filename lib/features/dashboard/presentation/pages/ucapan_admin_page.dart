// lib/features/dashboard/presentation/pages/ucapan_admin_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../shared/theme/app_theme.dart';
import '../providers/crud_providers.dart';
import '../widgets/crud_widgets.dart';
import '../widgets/monitor_widgets.dart';

class UcapanAdminPage extends ConsumerWidget {
  const UcapanAdminPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(ucapanRowsProvider);

    return HalamanCrud(
      judul: 'Ucapan Bupati',
      catatan: 'Kirim ke seorang warga, satu kelompok, atau seluruh masyarakat.',
      labelTambah: 'Tulis ucapan',
      onTambah: () => showDialog<void>(
        context: context,
        builder: (_) => const _FormUcapan(),
      ),
      anak: DaftarAsync<Map<String, dynamic>>(
        async: async,
        pesanKosong: 'Belum ada ucapan.',
        onSegarkan: () async => ref.invalidate(ucapanRowsProvider),
        bangun: (list) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final r = list[i];
            final terbit = (r['is_published'] as bool?) ?? false;
            final tipe = '${r['tipe']}';
            final penerima = (r['total_penerima'] as int?) ?? 0;

            return KartuBaris(
              judul: '${r['judul']}',
              subjudul: [
                _labelTipe(tipe),
                if (terbit) '$penerima penerima',
                if (terbit)
                  'dikirim ${tanggalIndo(
                      DateTime.tryParse('${r['published_at']}'))}',
              ].join(' · '),
              keterangan: '${r['isi'] ?? ''}',
              ikon: Icons.campaign_outlined,
              warna: AppTheme.emas,
              aktif: terbit,
              badge: BadgeKecil(
                teks: terbit ? 'TERKIRIM' : 'DRAF',
                warna: terbit ? AppTheme.hijau : AppTheme.teksLembut,
              ),
              onUbah: terbit
                  ? null
                  : () => showDialog<void>(
                        context: context,
                        builder: (_) => _FormUcapan(awal: r),
                      ),
              onHapus: terbit
                  ? null
                  : () async {
                      if (!await konfirmasiHapus(context, '${r['judul']}')) {
                        return;
                      }
                      await ref
                          .read(aksiCrudProvider.notifier)
                          .hapus('ucapan', r['id'] as String);
                    },
            );
          },
        ),
      ),
    );
  }

  static String _labelTipe(String t) {
    switch (t) {
      case 'personal':
        return 'Personal';
      case 'komunal':
        return 'Kelompok';
      default:
        return 'Seluruh warga';
    }
  }
}

// ============================================================
// FORM UCAPAN
// ============================================================
class _FormUcapan extends ConsumerStatefulWidget {
  const _FormUcapan({this.awal});
  final Map<String, dynamic>? awal;

  @override
  ConsumerState<_FormUcapan> createState() => _FormUcapanState();
}

class _FormUcapanState extends ConsumerState<_FormUcapan> {
  final _formKey = GlobalKey<FormState>();
  late final _judul = TextEditingController(text: '${widget.awal?['judul'] ?? ''}');
  late final _isi = TextEditingController(text: '${widget.awal?['isi'] ?? ''}');
  final _cariWarga = TextEditingController();
  final _usiaMin = TextEditingController();
  final _usiaMax = TextEditingController();

  late String _tipe = '${widget.awal?['tipe'] ?? 'broadcast'}';
  late final String? _media = widget.awal?['media_url'] as String?;

  final Map<String, String> _wargaTerpilih = {}; // id -> nama
  final Set<String> _kecamatan = {};
  final Set<String> _desa = {};
  final Set<String> _pekerjaan = {};
  String? _gender;

  List<Map<String, dynamic>> _hasilCari = const [];
  bool _mencari = false;
  int? _perkiraan;

  @override
  void initState() {
    super.initState();
    final t = widget.awal?['target'];
    if (t is Map) {
      _kecamatan.addAll(
        (t['kecamatan_ids'] as List?)?.map((e) => '$e') ?? const [],
      );
      _desa.addAll((t['desa_ids'] as List?)?.map((e) => '$e') ?? const []);
      _pekerjaan.addAll(
        (t['pekerjaan_ids'] as List?)?.map((e) => '$e') ?? const [],
      );
      _gender = t['gender'] as String?;
      if (t['usia_min'] != null) _usiaMin.text = '${t['usia_min']}';
      if (t['usia_max'] != null) _usiaMax.text = '${t['usia_max']}';
    }
  }

  @override
  void dispose() {
    _judul.dispose();
    _isi.dispose();
    _cariWarga.dispose();
    _usiaMin.dispose();
    _usiaMax.dispose();
    super.dispose();
  }

  Map<String, dynamic> get _target {
    switch (_tipe) {
      case 'personal':
        return {'profile_ids': _wargaTerpilih.keys.toList()};
      case 'komunal':
        return {
          if (_kecamatan.isNotEmpty) 'kecamatan_ids': _kecamatan.toList(),
          if (_desa.isNotEmpty) 'desa_ids': _desa.toList(),
          if (_pekerjaan.isNotEmpty) 'pekerjaan_ids': _pekerjaan.toList(),
          if (_gender != null) 'gender': _gender,
          if (int.tryParse(_usiaMin.text) != null)
            'usia_min': int.parse(_usiaMin.text),
          if (int.tryParse(_usiaMax.text) != null)
            'usia_max': int.parse(_usiaMax.text),
        };
      default:
        return <String, dynamic>{};
    }
  }

  Future<void> _cari() async {
    setState(() => _mencari = true);
    try {
      final hasil = await ref
          .read(crudRepositoryProvider)
          .cariWarga(_cariWarga.text);
      if (mounted) setState(() => _hasilCari = hasil);
    } finally {
      if (mounted) setState(() => _mencari = false);
    }
  }

  Future<void> _hitungPerkiraan() async {
    final jumlah = await ref.read(crudRepositoryProvider).hitungTargetWarga(
          desaIds: _desa.toList(),
          kecamatanIds: _kecamatan.toList(),
          pekerjaanIds: _pekerjaan.toList(),
          gender: _gender,
          usiaMin: int.tryParse(_usiaMin.text),
          usiaMax: int.tryParse(_usiaMax.text),
        );
    if (mounted) setState(() => _perkiraan = jumlah);
  }

  Future<void> _simpan({required bool kirim}) async {
    if (!_formKey.currentState!.validate()) return;
    if (_tipe == 'personal' && _wargaTerpilih.isEmpty) {
      pesanCrud(context, 'Pilih minimal satu warga penerima.', galat: true);
      return;
    }

    final jumlah = await ref.read(aksiCrudProvider.notifier).simpanUcapan(
      {
        'tipe': _tipe,
        'judul': _judul.text,
        'isi': _isi.text,
        'media_url': _media,
        'target': _target,
      },
      id: widget.awal?['id'] as String?,
      sebarkan: kirim,
    );

    if (!mounted) return;
    final e = ref.read(aksiCrudProvider).error;
    if (e != null) {
      pesanCrud(context, pesanCrudError(e), galat: true);
      return;
    }
    Navigator.of(context).pop();
    pesanCrud(
      context,
      kirim
          ? 'Ucapan dikirim ke ${jumlah ?? 0} warga.'
          : 'Ucapan tersimpan sebagai draf.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final sibuk = ref.watch(aksiCrudProvider).isLoading;

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: const Text('Ucapan Bupati'),
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  onPressed: sibuk ? null : () => Navigator.of(context).pop(),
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'broadcast',
                            icon: Icon(Icons.public),
                            label: Text('Semua'),
                          ),
                          ButtonSegment(
                            value: 'komunal',
                            icon: Icon(Icons.groups_outlined),
                            label: Text('Kelompok'),
                          ),
                          ButtonSegment(
                            value: 'personal',
                            icon: Icon(Icons.person_outline),
                            label: Text('Personal'),
                          ),
                        ],
                        selected: {_tipe},
                        onSelectionChanged: sibuk
                            ? null
                            : (v) => setState(() {
                                  _tipe = v.first;
                                  _perkiraan = null;
                                }),
                      ),
                      const SizedBox(height: 16),
                      Isian(ctrl: _judul, label: 'Judul ucapan', wajib: true),
                      Isian(
                        ctrl: _isi,
                        label: 'Isi ucapan',
                        wajib: true,
                        baris: 6,
                      ),
                      const Divider(height: 26),
                      if (_tipe == 'personal') _bagianPersonal(sibuk),
                      if (_tipe == 'komunal') _bagianKomunal(sibuk),
                      if (_tipe == 'broadcast')
                        const Text(
                          'Ucapan akan diterima seluruh akun masyarakat yang '
                          'aktif.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.teksLembut,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: sibuk ? null : () => _simpan(kirim: false),
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Simpan draf'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: sibuk ? null : () => _simpan(kirim: true),
                      icon: sibuk
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send),
                      label: const Text('Kirim sekarang'),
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

  // ---------- PERSONAL ----------
  Widget _bagianPersonal(bool sibuk) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Penerima',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _cariWarga,
                enabled: !sibuk,
                decoration: const InputDecoration(
                  hintText: 'Cari nama atau NIK (min. 3 huruf)',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
                onSubmitted: (_) => _cari(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: sibuk || _mencari ? null : _cari,
              icon: _mencari
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    )
                  : const Icon(Icons.arrow_forward),
            ),
          ],
        ),
        if (_hasilCari.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            constraints: const BoxConstraints(maxHeight: 190),
            decoration: BoxDecoration(
              border: Border.all(color: AppTheme.garis),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _hasilCari.length,
              itemBuilder: (context, i) {
                final w = _hasilCari[i];
                final id = w['id'] as String;
                final dipilih = _wargaTerpilih.containsKey(id);
                return CheckboxListTile(
                  dense: true,
                  value: dipilih,
                  title: Text(
                    '${w['nama_lengkap']}',
                    style: const TextStyle(fontSize: 13.5),
                  ),
                  subtitle: Text(
                    'NIK ${w['nik'] ?? '-'}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  onChanged: (v) => setState(() {
                    if (v == true) {
                      _wargaTerpilih[id] = '${w['nama_lengkap']}';
                    } else {
                      _wargaTerpilih.remove(id);
                    }
                  }),
                );
              },
            ),
          ),
        ],
        if (_wargaTerpilih.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            '${_wargaTerpilih.length} penerima dipilih',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.primer,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in _wargaTerpilih.entries)
                Chip(
                  label: Text(e.value, style: const TextStyle(fontSize: 12)),
                  onDeleted: () =>
                      setState(() => _wargaTerpilih.remove(e.key)),
                ),
            ],
          ),
        ],
      ],
    );
  }

  // ---------- KOMUNAL ----------
  Widget _bagianKomunal(bool sibuk) {
    final kecamatan = ref.watch(kecamatanRowsProvider).valueOrNull ?? const [];
    final desa = ref.watch(desaRowsProvider(null)).valueOrNull ?? const [];
    final pekerjaan = ref.watch(pekerjaanRowsProvider).valueOrNull ?? const [];

    final desaTampil = _kecamatan.isEmpty
        ? desa
        : desa.where((d) => _kecamatan.contains(d['kecamatan_id'])).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Sasaran kelompok',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        const Text(
          'Kosongkan sebuah kategori berarti tidak menyaring pada kategori itu.',
          style: TextStyle(fontSize: 11.5, color: AppTheme.teksLembut),
        ),
        const SizedBox(height: 12),
        _Pilihan(
          judul: 'Kecamatan',
          item: [
            for (final k in kecamatan) (k['id'] as String, '${k['nama']}'),
          ],
          terpilih: _kecamatan,
          aktif: !sibuk,
          onUbah: () => setState(() => _perkiraan = null),
        ),
        _Pilihan(
          judul: 'Desa / Kelurahan',
          item: [
            for (final d in desaTampil)
              (
                d['id'] as String,
                '${d['jenis'] == 'kelurahan' ? 'Kel.' : 'Desa'} ${d['nama']}',
              ),
          ],
          terpilih: _desa,
          aktif: !sibuk,
          onUbah: () => setState(() => _perkiraan = null),
        ),
        _Pilihan(
          judul: 'Pekerjaan',
          item: [
            for (final p in pekerjaan) (p['id'] as String, '${p['nama']}'),
          ],
          terpilih: _pekerjaan,
          aktif: !sibuk,
          onUbah: () => setState(() => _perkiraan = null),
        ),
        const SizedBox(height: 8),
        const Text(
          'Jenis kelamin',
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final g in const [(null, 'Semua'), ('L', 'Laki-laki'), ('P', 'Perempuan')])
              ChoiceChip(
                label: Text(g.$2),
                selected: _gender == g.$1,
                onSelected: sibuk
                    ? null
                    : (_) => setState(() {
                          _gender = g.$1;
                          _perkiraan = null;
                        }),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Isian(
                ctrl: _usiaMin,
                label: 'Usia minimal',
                tipe: TextInputType.number,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Isian(
                ctrl: _usiaMax,
                label: 'Usia maksimal',
                tipe: TextInputType.number,
              ),
            ),
          ],
        ),
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: sibuk ? null : _hitungPerkiraan,
              icon: const Icon(Icons.groups_outlined, size: 18),
              label: const Text('Hitung perkiraan penerima'),
            ),
            const SizedBox(width: 12),
            if (_perkiraan != null)
              Text(
                '$_perkiraan warga',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primer,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Daftar chip pilih-banyak yang dapat dilipat.
class _Pilihan extends StatefulWidget {
  const _Pilihan({
    required this.judul,
    required this.item,
    required this.terpilih,
    required this.aktif,
    required this.onUbah,
  });

  final String judul;
  final List<(String, String)> item;
  final Set<String> terpilih;
  final bool aktif;
  final VoidCallback onUbah;

  @override
  State<_Pilihan> createState() => _PilihanState();
}

class _PilihanState extends State<_Pilihan> {
  bool _buka = false;

  @override
  Widget build(BuildContext context) {
    if (widget.item.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _buka = !_buka),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Text(
                    widget.judul,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (widget.terpilih.isNotEmpty)
                    BadgeKecil(
                      teks: '${widget.terpilih.length} dipilih',
                      warna: AppTheme.primer,
                    ),
                  const Spacer(),
                  Icon(
                    _buka ? Icons.expand_less : Icons.expand_more,
                    size: 20,
                    color: AppTheme.teksLembut,
                  ),
                ],
              ),
            ),
          ),
          if (_buka)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 190),
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (id, label) in widget.item)
                      FilterChip(
                        label: Text(label, style: const TextStyle(fontSize: 12)),
                        selected: widget.terpilih.contains(id),
                        onSelected: widget.aktif
                            ? (v) {
                                setState(() {
                                  if (v) {
                                    widget.terpilih.add(id);
                                  } else {
                                    widget.terpilih.remove(id);
                                  }
                                });
                                widget.onUbah();
                              }
                            : null,
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
