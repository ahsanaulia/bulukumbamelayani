// lib/features/dashboard/presentation/pages/informasi_admin_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../shared/theme/app_theme.dart';
import '../providers/crud_providers.dart';
import '../widgets/crud_widgets.dart';
import '../widgets/monitor_widgets.dart';

class InformasiAdminPage extends ConsumerWidget {
  const InformasiAdminPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(informasiRowsProvider);

    return HalamanCrud(
      judul: 'Informasi & Pembangunan',
      catatan: 'Tampil pada beranda aplikasi masyarakat begitu diterbitkan.',
      labelTambah: 'Tulis informasi',
      onTambah: () => showDialog<void>(
        context: context,
        builder: (_) => const _FormInformasi(),
      ),
      anak: DaftarAsync<Map<String, dynamic>>(
        async: async,
        pesanKosong: 'Belum ada informasi.',
        onSegarkan: () async => ref.invalidate(informasiRowsProvider),
        bangun: (list) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final r = list[i];
            final terbit = (r['is_published'] as bool?) ?? false;
            final pembangunan = r['jenis'] == 'pembangunan';
            final opd = r['opd'];

            return KartuBaris(
              judul: '${r['judul']}',
              subjudul: [
                pembangunan ? 'Pembangunan' : 'Informasi Umum',
                if (opd is Map) '${opd['singkatan'] ?? opd['nama']}',
                if (terbit) 'terbit ${tanggalIndo(
                    DateTime.tryParse('${r['published_at']}'))}',
              ].join(' · '),
              keterangan: '${r['ringkasan'] ?? r['isi'] ?? ''}',
              ikon: pembangunan ? Icons.construction : Icons.article_outlined,
              warna: pembangunan ? AppTheme.emas : AppTheme.primerTerang,
              aktif: terbit,
              badge: BadgeKecil(
                teks: terbit ? 'TERBIT' : 'DRAF',
                warna: terbit ? AppTheme.hijau : AppTheme.teksLembut,
              ),
              onUbah: () => showDialog<void>(
                context: context,
                builder: (_) => _FormInformasi(awal: r),
              ),
              onToggleAktif: (v) => ref
                  .read(aksiCrudProvider.notifier)
                  .setTerbitInformasi(r['id'] as String, v),
              onHapus: () async {
                if (!await konfirmasiHapus(context, '${r['judul']}')) return;
                await ref
                    .read(aksiCrudProvider.notifier)
                    .hapus('informasi', r['id'] as String);
              },
            );
          },
        ),
      ),
    );
  }
}

class _FormInformasi extends ConsumerStatefulWidget {
  const _FormInformasi({this.awal});
  final Map<String, dynamic>? awal;

  @override
  ConsumerState<_FormInformasi> createState() => _FormInformasiState();
}

class _FormInformasiState extends ConsumerState<_FormInformasi> {
  final _formKey = GlobalKey<FormState>();
  late final _judul = TextEditingController(text: '${widget.awal?['judul'] ?? ''}');
  late final _ringkasan =
      TextEditingController(text: '${widget.awal?['ringkasan'] ?? ''}');
  late final _isi = TextEditingController(text: '${widget.awal?['isi'] ?? ''}');

  late String _jenis = '${widget.awal?['jenis'] ?? 'umum'}';
  late String? _opdId = widget.awal?['opd_id'] as String?;
  late final String? _cover = widget.awal?['cover_url'] as String?;
  late bool _pinned = (widget.awal?['is_pinned'] as bool?) ?? false;

  @override
  void dispose() {
    _judul.dispose();
    _ringkasan.dispose();
    _isi.dispose();
    super.dispose();
  }

  Future<void> _simpan({required bool terbitkan}) async {
    if (!_formKey.currentState!.validate()) return;

    final ok = await ref.read(aksiCrudProvider.notifier).simpanInformasi(
      {
        'jenis': _jenis,
        'judul': _judul.text,
        'ringkasan': _ringkasan.text,
        'isi': _isi.text,
        'cover_url': _cover,
        'opd_id': _opdId,
        'is_pinned': _pinned,
      },
      id: widget.awal?['id'] as String?,
      terbitkan: terbitkan,
    );

    if (!mounted) return;
    final e = ref.read(aksiCrudProvider).error;
    if (ok) Navigator.of(context).pop();
    pesanCrud(
      context,
      ok
          ? (terbitkan
              ? 'Informasi diterbitkan ke beranda masyarakat.'
              : 'Tersimpan sebagai draf.')
          : pesanCrudError(e ?? 'Gagal menyimpan'),
      galat: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sibuk = ref.watch(aksiCrudProvider).isLoading;
    final opdList = ref.watch(opdRowsProvider).valueOrNull ?? const [];

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 700),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: Text(
                widget.awal == null ? 'Tulis informasi' : 'Ubah informasi',
              ),
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  onPressed:
                      sibuk ? null : () => Navigator.of(context).pop(),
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
                            value: 'umum',
                            icon: Icon(Icons.article_outlined),
                            label: Text('Umum'),
                          ),
                          ButtonSegment(
                            value: 'pembangunan',
                            icon: Icon(Icons.construction),
                            label: Text('Pembangunan'),
                          ),
                        ],
                        selected: {_jenis},
                        onSelectionChanged: sibuk
                            ? null
                            : (v) => setState(() => _jenis = v.first),
                      ),
                      const SizedBox(height: 16),
                      Isian(ctrl: _judul, label: 'Judul', wajib: true),
                      Isian(
                        ctrl: _ringkasan,
                        label: 'Ringkasan',
                        baris: 2,
                        bantuan: 'Muncul pada kartu di beranda warga',
                      ),
                      Isian(
                        ctrl: _isi,
                        label: 'Isi lengkap',
                        wajib: true,
                        baris: 6,
                      ),
                      DropdownButtonFormField<String?>(
                        key: ValueKey('opd-$_opdId'),
                        initialValue: _opdId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Sumber / OPD penerbit',
                          prefixIcon: Icon(Icons.apartment_outlined),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Pemkab Bulukumba'),
                          ),
                          for (final o in opdList)
                            DropdownMenuItem<String?>(
                              value: o['id'] as String,
                              child: Text(
                                '${o['nama']}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged:
                            sibuk ? null : (v) => setState(() => _opdId = v),
                      ),
                      const SizedBox(height: 6),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _pinned,
                        onChanged:
                            sibuk ? null : (v) => setState(() => _pinned = v),
                        title: const Text('Sematkan di urutan teratas'),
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
                      onPressed:
                          sibuk ? null : () => _simpan(terbitkan: false),
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Simpan draf'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: sibuk ? null : () => _simpan(terbitkan: true),
                      icon: sibuk
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.publish),
                      label: const Text('Terbitkan'),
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
