// lib/features/dashboard/presentation/pages/kategori_page.dart
//
// Pengelolaan kategori aduan — menggantikan menu "Jenis Laporan".
// Kategori TIDAK terikat OPD: penentuan SKPD dilakukan lewat disposisi.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/ikon_laporan.dart';
import '../../../../shared/theme/app_theme.dart';
import '../providers/crud_providers.dart';
import '../widgets/crud_widgets.dart';

/// Pilihan ikon yang dikenali aplikasi warga.
const List<(String, String)> _pilihanIkon = [
  ('jalan', 'Jalan & jembatan'),
  ('air', 'Air bersih'),
  ('listrik', 'Listrik & lampu'),
  ('sampah', 'Sampah & kebersihan'),
  ('kesehatan', 'Kesehatan'),
  ('pendidikan', 'Pendidikan'),
  ('keamanan', 'Keamanan'),
  ('bencana', 'Bencana & darurat'),
  ('layanan', 'Pelayanan publik'),
  ('lainnya', 'Lainnya'),
];

class KategoriPage extends ConsumerWidget {
  const KategoriPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(kategoriRowsProvider);

    return HalamanCrud(
      judul: 'Kategori Aduan',
      catatan: 'Pilihan yang dilihat warga saat membuat aduan. Kategori tidak '
          'terikat OPD — penentuan SKPD dilakukan melalui disposisi.',
      labelTambah: 'Tambah kategori',
      onTambah: () => showDialog<void>(
        context: context,
        builder: (_) => const _FormKategori(),
      ),
      anak: DaftarAsync<Map<String, dynamic>>(
        async: async,
        pesanKosong: 'Belum ada kategori aduan.',
        onSegarkan: () async => ref.invalidate(kategoriRowsProvider),
        bangun: (list) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final r = list[i];
            final warna = AppTheme.dariHex(r['warna'] as String?, AppTheme.primer);
            final aktif = (r['is_active'] as bool?) ?? true;

            return KartuBaris(
              judul: '${r['nama']}',
              subjudul: [
                '${r['kode']}',
                'SLA ${r['sla_darurat_jam']}/${r['sla_penting_jam']}/'
                    '${r['sla_umum_jam']} jam',
                'urutan ${r['urutan']}',
              ].join(' · '),
              keterangan: '${r['deskripsi'] ?? ''}',
              ikon: ikonKategori(r['ikon'] as String?, '${r['nama']}'),
              warna: warna,
              aktif: aktif,
              onUbah: () => showDialog<void>(
                context: context,
                builder: (_) => _FormKategori(awal: r),
              ),
              onToggleAktif: (v) => ref
                  .read(aksiCrudProvider.notifier)
                  .setAktif('kategori_laporan', r['id'] as String, v),
              onHapus: () async {
                if (!await konfirmasiHapus(context, '${r['nama']}')) return;
                await ref
                    .read(aksiCrudProvider.notifier)
                    .hapus('kategori_laporan', r['id'] as String);
              },
            );
          },
        ),
      ),
    );
  }
}

class _FormKategori extends ConsumerStatefulWidget {
  const _FormKategori({this.awal});
  final Map<String, dynamic>? awal;

  @override
  ConsumerState<_FormKategori> createState() => _FormKategoriState();
}

class _FormKategoriState extends ConsumerState<_FormKategori> {
  final _formKey = GlobalKey<FormState>();

  late final _kode = TextEditingController(text: '${widget.awal?['kode'] ?? ''}');
  late final _nama = TextEditingController(text: '${widget.awal?['nama'] ?? ''}');
  late final _deskripsi =
      TextEditingController(text: '${widget.awal?['deskripsi'] ?? ''}');
  late final _contoh =
      TextEditingController(text: '${widget.awal?['contoh'] ?? ''}');
  late final _warna =
      TextEditingController(text: '${widget.awal?['warna'] ?? '#0B4F8F'}');
  late final _darurat = TextEditingController(
      text: '${widget.awal?['sla_darurat_jam'] ?? 24}');
  late final _penting = TextEditingController(
      text: '${widget.awal?['sla_penting_jam'] ?? 72}');
  late final _umum =
      TextEditingController(text: '${widget.awal?['sla_umum_jam'] ?? 168}');
  late final _urutan =
      TextEditingController(text: '${widget.awal?['urutan'] ?? 0}');

  late String _ikon = '${widget.awal?['ikon'] ?? 'lainnya'}';

  @override
  void dispose() {
    for (final c in [
      _kode, _nama, _deskripsi, _contoh, _warna,
      _darurat, _penting, _umum, _urutan,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    final ok = await ref.read(aksiCrudProvider.notifier).simpan(
      'kategori_laporan',
      {
        'kode': _kode.text.trim().toUpperCase(),
        'nama': _nama.text.trim(),
        'deskripsi': _deskripsi.text.trim(),
        'contoh': _contoh.text.trim(),
        'ikon': _ikon,
        'warna': _warna.text.trim(),
        'sla_darurat_jam': int.tryParse(_darurat.text) ?? 24,
        'sla_penting_jam': int.tryParse(_penting.text) ?? 72,
        'sla_umum_jam': int.tryParse(_umum.text) ?? 168,
        'urutan': int.tryParse(_urutan.text) ?? 0,
      },
      id: widget.awal?['id'] as String?,
    );

    if (!mounted) return;
    final e = ref.read(aksiCrudProvider).error;
    if (ok) Navigator.of(context).pop();
    pesanCrud(
      context,
      ok ? 'Kategori tersimpan.' : pesanCrudError(e ?? 'Gagal menyimpan'),
      galat: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sibuk = ref.watch(aksiCrudProvider).isLoading;
    final warna = AppTheme.dariHex(_warna.text, AppTheme.primer);

    return DialogForm(
      judul: widget.awal == null ? 'Tambah kategori' : 'Ubah kategori',
      sedangSimpan: sibuk,
      onSimpan: _simpan,
      isi: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: warna.withAlpha(30),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    ikonKategori(_ikon, _nama.text),
                    color: warna,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Begini kategori ini akan tampil pada aplikasi warga.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.teksLembut,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Isian(
              ctrl: _nama,
              label: 'Nama kategori',
              wajib: true,
              aktif: !sibuk,
              bantuan: 'Dibaca warga. Pakai bahasa sehari-hari.',
            ),
            Isian(
              ctrl: _kode,
              label: 'Kode',
              wajib: true,
              aktif: !sibuk,
              bantuan: 'Huruf kapital tanpa spasi, mis. INFRA',
            ),
            Isian(
              ctrl: _deskripsi,
              label: 'Keterangan',
              baris: 2,
              aktif: !sibuk,
            ),
            Isian(
              ctrl: _contoh,
              label: 'Contoh aduan',
              baris: 2,
              aktif: !sibuk,
              bantuan: 'Tampil sebagai petunjuk pada form warga',
            ),

            DropdownButtonFormField<String>(
              key: ValueKey('ikon-$_ikon'),
              initialValue: _ikon,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Ikon',
                prefixIcon: Icon(Icons.emoji_symbols_outlined),
              ),
              items: [
                for (final (kunci, label) in _pilihanIkon)
                  DropdownMenuItem(
                    value: kunci,
                    child: Row(
                      children: [
                        Icon(ikonKategori(kunci, label), size: 18),
                        const SizedBox(width: 10),
                        Text(label),
                      ],
                    ),
                  ),
              ],
              onChanged: sibuk ? null : (v) => setState(() => _ikon = v ?? 'lainnya'),
            ),
            const SizedBox(height: 12),

            Isian(
              ctrl: _warna,
              label: 'Warna (#RRGGBB)',
              aktif: !sibuk,
              ikon: Icons.palette_outlined,
            ),

            const SizedBox(height: 4),
            const Text(
              'Target waktu layanan (jam)',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.teks,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Isian(
                    ctrl: _darurat,
                    label: 'Darurat',
                    tipe: TextInputType.number,
                    aktif: !sibuk,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Isian(
                    ctrl: _penting,
                    label: 'Penting',
                    tipe: TextInputType.number,
                    aktif: !sibuk,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Isian(
                    ctrl: _umum,
                    label: 'Umum',
                    tipe: TextInputType.number,
                    aktif: !sibuk,
                  ),
                ),
              ],
            ),

            Isian(
              ctrl: _urutan,
              label: 'Urutan tampil',
              tipe: TextInputType.number,
              aktif: !sibuk,
            ),
          ],
        ),
      ),
    );
  }
}
