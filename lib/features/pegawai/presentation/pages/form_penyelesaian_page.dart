// lib/features/pegawai/presentation/pages/form_penyelesaian_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/foto_service.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../laporan/data/laporan_models.dart';
import '../providers/tugas_providers.dart';

Future<void> bukaFormPenyelesaian(BuildContext context, Laporan laporan) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FormPenyelesaianPage(laporan: laporan),
      ),
    );

class FormPenyelesaianPage extends ConsumerStatefulWidget {
  const FormPenyelesaianPage({super.key, required this.laporan});

  final Laporan laporan;

  @override
  ConsumerState<FormPenyelesaianPage> createState() =>
      _FormPenyelesaianPageState();
}

class _FormPenyelesaianPageState extends ConsumerState<FormPenyelesaianPage> {
  final _formKey = GlobalKey<FormState>();
  final _deskripsi = TextEditingController();
  final List<FotoTerpilih> _foto = [];
  bool _final = true;

  @override
  void dispose() {
    _deskripsi.dispose();
    super.dispose();
  }

  Future<void> _ambilKamera() async {
    if (_foto.length >= FotoService.maksFoto) return;
    try {
      final f = await FotoService.dariKamera();
      if (f != null && mounted) setState(() => _foto.add(f));
    } catch (e) {
      _pesan(pesanTugasError(e), galat: true);
    }
  }

  Future<void> _ambilGaleri() async {
    final sisa = FotoService.maksFoto - _foto.length;
    if (sisa <= 0) return;
    try {
      final list = await FotoService.dariGaleri(sisa: sisa);
      if (mounted && list.isNotEmpty) setState(() => _foto.addAll(list));
    } catch (e) {
      _pesan(pesanTugasError(e), galat: true);
    }
  }

  void _pesan(String teks, {bool galat = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(teks),
        backgroundColor: galat ? AppTheme.merah : AppTheme.hijau,
      ),
    );
  }

  Future<void> _kirim() async {
    if (!_formKey.currentState!.validate()) return;

    if (_foto.isEmpty) {
      _pesan('Foto bukti wajib dilampirkan.', galat: true);
      return;
    }

    final lokasi = ref.read(lokasiPenyelesaianProvider).valueOrNull;
    if (lokasi == null) {
      _pesan(
        'Titik lokasi belum didapat. Tekan "Ambil ulang" pada kartu lokasi.',
        galat: true,
      );
      return;
    }

    // Aduan yang sudah ditugaskan pasti sudah didisposisikan, jadi opdId
    // tidak mungkin kosong di sini. Dijaga agar aman dari perubahan alur.
    final opdId = widget.laporan.opdId;
    if (opdId == null) {
      _pesan(
        'Aduan ini belum didisposisikan ke OPD mana pun.',
        galat: true,
      );
      return;
    }

    final ok = await ref.read(aksiTugasProvider.notifier).kirimPenyelesaian(
          laporanId: widget.laporan.id,
          opdId: opdId,
          deskripsi: _deskripsi.text,
          lokasi: lokasi,
          foto: _foto,
          isFinal: _final,
        );

    if (!mounted) return;
    if (ok) {
      Navigator.of(context)
        ..pop()
        ..pop();
      _pesan(_final
          ? 'Penyelesaian terkirim. Laporan ditutup.'
          : 'Laporan kemajuan terkirim.');
    } else {
      final e = ref.read(aksiTugasProvider).error;
      _pesan(pesanTugasError(e ?? 'Gagal mengirim penyelesaian'), galat: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sibuk = ref.watch(aksiTugasProvider).isLoading;
    final lokasi = ref.watch(lokasiPenyelesaianProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Kirim Penyelesaian')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
          children: [
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppTheme.primerMuda,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.laporan.nomorTiket ?? '-',
                    style: const TextStyle(
                      fontSize: 10.5,
                      letterSpacing: 0.4,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primer,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.laporan.judul,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.teks,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            const _Label('Uraian pekerjaan', wajib: true),
            TextFormField(
              controller: _deskripsi,
              minLines: 4,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText:
                    'Jelaskan tindakan yang dilakukan, bahan yang dipakai, '
                    'dan kondisi akhir di lapangan.',
              ),
              validator: (v) => (v == null || v.trim().length < 10)
                  ? 'Uraian minimal 10 karakter'
                  : null,
            ),
            const SizedBox(height: 18),

            _Label('Foto bukti (${_foto.length}/${FotoService.maksFoto})',
                wajib: true),
            const SizedBox(height: 6),
            _PilihFoto(
              foto: _foto,
              onKamera: sibuk ? null : _ambilKamera,
              onGaleri: sibuk ? null : _ambilGaleri,
              onHapus: (i) => setState(() => _foto.removeAt(i)),
            ),
            const SizedBox(height: 18),

            const _Label('Titik lokasi penyelesaian', wajib: true),
            const SizedBox(height: 6),
            _KartuLokasi(
              async: lokasi,
              onUlang: () =>
                  ref.read(lokasiPenyelesaianProvider.notifier).ambilUlang(),
            ),
            const SizedBox(height: 18),

            Container(
              decoration: BoxDecoration(
                color: AppTheme.kartu,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.garis),
              ),
              child: SwitchListTile(
                value: _final,
                onChanged: sibuk ? null : (v) => setState(() => _final = v),
                title: const Text(
                  'Tutup laporan (penyelesaian akhir)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  _final
                      ? 'Status aduan menjadi SELESAI dan pelapor diberi tahu.'
                      : 'Hanya laporan kemajuan; aduan tetap dalam proses.',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              backgroundColor: AppTheme.hijau,
            ),
            onPressed: sibuk ? null : _kirim,
            icon: sibuk
                ? const SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.send),
            label: Text(sibuk ? 'Mengirim…' : 'Kirim penyelesaian'),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.teks, {this.wajib = false});

  final String teks;
  final bool wajib;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            teks,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.teks,
            ),
          ),
          if (wajib)
            const Text(' *', style: TextStyle(color: AppTheme.merah)),
        ],
      ),
    );
  }
}

class _PilihFoto extends StatelessWidget {
  const _PilihFoto({
    required this.foto,
    required this.onKamera,
    required this.onGaleri,
    required this.onHapus,
  });

  final List<FotoTerpilih> foto;
  final VoidCallback? onKamera;
  final VoidCallback? onGaleri;
  final void Function(int) onHapus;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (foto.isNotEmpty)
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: foto.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) => Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      foto[i].bytes,
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    right: 2,
                    top: 2,
                    child: InkWell(
                      onTap: () => onHapus(i),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close,
                            size: 14, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (foto.isNotEmpty) const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onKamera,
                icon: const Icon(Icons.photo_camera_outlined, size: 19),
                label: const Text('Kamera'),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onGaleri,
                icon: const Icon(Icons.photo_library_outlined, size: 19),
                label: const Text('Galeri'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _KartuLokasi extends StatelessWidget {
  const _KartuLokasi({required this.async, required this.onUlang});

  final AsyncValue<dynamic> async;
  final Future<void> Function() onUlang;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppTheme.kartu,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.garis),
      ),
      child: async.when(
        loading: () => const Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            ),
            SizedBox(width: 11),
            Text('Mengambil titik GPS…',
                style: TextStyle(fontSize: 13, color: AppTheme.teksLembut)),
          ],
        ),
        error: (e, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_off, color: AppTheme.merah, size: 20),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    pesanTugasError(e),
                    style: const TextStyle(fontSize: 12.5, color: AppTheme.merah),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onUlang,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Ambil ulang'),
            ),
          ],
        ),
        data: (t) => t == null
            ? const Text('Lokasi belum tersedia.')
            : Row(
                children: [
                  const Icon(Icons.my_location,
                      color: AppTheme.hijau, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${t.koordinat}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.teks,
                          ),
                        ),
                        if (t.alamat != null)
                          Text(
                            '${t.alamat}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.teksLembut,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Ambil ulang',
                    onPressed: onUlang,
                    icon: const Icon(Icons.refresh, size: 20),
                  ),
                ],
              ),
      ),
    );
  }
}
