// lib/features/dashboard/presentation/pages/form_penyelesaian_kantor_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/foto_service.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../laporan/data/laporan_models.dart';
import '../../../master/data/master_models.dart';
import '../providers/monitor_providers.dart';

/// Formulir penyelesaian di kantor (tanpa petugas lapangan) — dipakai dari
/// Kontrol maupun dari halaman detail Aduan, keduanya lewat `PanelKontrol`.
/// Berbeda dari formulir pegawai: lokasi bukan GPS, melainkan koordinat
/// kantor OPD, dan label bukti disesuaikan untuk dokumen/tangkapan layar.
Future<bool?> bukaFormPenyelesaianKantor(
  BuildContext context, {
  required Laporan laporan,
  required Opd? opd,
}) =>
    Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => FormPenyelesaianKantorPage(laporan: laporan, opd: opd),
      ),
    );

class FormPenyelesaianKantorPage extends ConsumerStatefulWidget {
  const FormPenyelesaianKantorPage({
    super.key,
    required this.laporan,
    required this.opd,
  });

  final Laporan laporan;
  final Opd? opd;

  @override
  ConsumerState<FormPenyelesaianKantorPage> createState() =>
      _FormPenyelesaianKantorPageState();
}

class _FormPenyelesaianKantorPageState
    extends ConsumerState<FormPenyelesaianKantorPage> {
  final _formKey = GlobalKey<FormState>();
  final _deskripsi = TextEditingController();
  final List<FotoTerpilih> _foto = [];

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
      _pesan('Gagal mengambil foto: $e', galat: true);
    }
  }

  Future<void> _ambilGaleri() async {
    final sisa = FotoService.maksFoto - _foto.length;
    if (sisa <= 0) return;
    try {
      final list = await FotoService.dariGaleri(sisa: sisa);
      if (mounted && list.isNotEmpty) setState(() => _foto.addAll(list));
    } catch (e) {
      _pesan('Gagal mengambil berkas: $e', galat: true);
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
      _pesan('Dokumen/foto bukti penyelesaian wajib dilampirkan.',
          galat: true);
      return;
    }
    final opdId = widget.laporan.opdId;
    if (opdId == null) {
      _pesan('Aduan ini belum didisposisikan ke OPD mana pun.', galat: true);
      return;
    }
    if (widget.opd == null || !widget.opd!.punyaKoordinat) {
      _pesan(
        'Koordinat kantor OPD belum diisi. Lengkapi dulu di Data → OPD.',
        galat: true,
      );
      return;
    }

    final ok =
        await ref.read(aksiMonitorProvider.notifier).kirimPenyelesaianKantor(
              laporanId: widget.laporan.id,
              opdId: opdId,
              deskripsi: _deskripsi.text,
              latitude: widget.opd!.latitude!,
              longitude: widget.opd!.longitude!,
              foto: _foto,
            );

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      _pesan('Penyelesaian di kantor terkirim. Aduan ditutup.');
    } else {
      final e = ref.read(aksiMonitorProvider).error;
      _pesan(
        e == null ? 'Gagal mengirim penyelesaian.' : pesanMonitorError(e),
        galat: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sibuk = ref.watch(aksiMonitorProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Penyelesaian di Kantor')),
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

            const _Label('Deskripsi penyelesaian', wajib: true),
            TextFormField(
              controller: _deskripsi,
              minLines: 4,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Jelaskan tindakan/jawaban yang diberikan kepada '
                    'pelapor dan bagaimana aduan ini diselesaikan.',
              ),
              validator: (v) => (v == null || v.trim().length < 10)
                  ? 'Deskripsi minimal 10 karakter'
                  : null,
            ),
            const SizedBox(height: 18),

            _Label(
              'Dokumen/foto bukti penyelesaian (${_foto.length}/${FotoService.maksFoto})',
              wajib: true,
            ),
            const SizedBox(height: 4),
            const Text(
              'Boleh berupa surat jawaban, dokumen, atau tangkapan layar.',
              style: TextStyle(fontSize: 11.5, color: AppTheme.teksLembut),
            ),
            const SizedBox(height: 8),
            _PilihFotoKantor(
              foto: _foto,
              onKamera: sibuk ? null : _ambilKamera,
              onGaleri: sibuk ? null : _ambilGaleri,
              onHapus: (i) => setState(() => _foto.removeAt(i)),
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
            label: Text(sibuk ? 'Mengirim…' : 'Selesaikan aduan'),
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

class _PilihFotoKantor extends StatelessWidget {
  const _PilihFotoKantor({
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
                icon: const Icon(Icons.upload_file_outlined, size: 19),
                label: const Text('Berkas/Galeri'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
