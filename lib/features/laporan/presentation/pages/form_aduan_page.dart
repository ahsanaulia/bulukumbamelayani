// lib/features/laporan/presentation/pages/form_aduan_page.dart
//
// SATU PINTU: warga tidak memilih OPD dan tidak memilih jenis laporan.
// Kategori dipilih dari dropdown yang isinya dikelola admin Dinas Kominfo.
// Tingkat prioritas dihapus — seluruh aduan masuk dengan bobot yang sama.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/foto_service.dart';
import '../../../../core/services/lokasi_service.dart';
import '../../../../core/utils/ikon_laporan.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../master/data/master_models.dart';
import '../../../master/presentation/providers/master_providers.dart';
import '../providers/laporan_providers.dart';

class FormAduanPage extends ConsumerStatefulWidget {
  const FormAduanPage({super.key, this.kategoriAwal});

  /// Kategori yang sudah dipilih dari tempat lain. Boleh kosong.
  final KategoriLaporan? kategoriAwal;

  @override
  ConsumerState<FormAduanPage> createState() => _FormAduanPageState();
}

class _FormAduanPageState extends ConsumerState<FormAduanPage> {
  final _formKey = GlobalKey<FormState>();
  final _judulCtrl = TextEditingController();
  final _deskripsiCtrl = TextEditingController();
  final _alamatCtrl = TextEditingController();

  final List<FotoTerpilih> _foto = [];
  KategoriLaporan? _kategori;
  bool _sembunyikanIdentitas = false;
  bool _alamatDisunting = false;

  @override
  void initState() {
    super.initState();
    _kategori = widget.kategoriAwal;
    _alamatCtrl.addListener(() => _alamatDisunting = true);
  }

  @override
  void dispose() {
    _judulCtrl.dispose();
    _deskripsiCtrl.dispose();
    _alamatCtrl.dispose();
    super.dispose();
  }

  Color get _aksen =>
      AppTheme.dariHex(_kategori?.warna, AppTheme.primer);

  void _pesan(String teks, {bool galat = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        content: Text(teks),
        backgroundColor: galat ? AppTheme.merah : AppTheme.hijau,
      ),
    );
  }

  Future<void> _tambahFoto(bool kamera) async {
    final sisa = FotoService.maksFoto - _foto.length;
    if (sisa <= 0) {
      _pesan('Maksimal ${FotoService.maksFoto} foto.');
      return;
    }
    try {
      if (kamera) {
        final f = await FotoService.dariKamera();
        if (f != null) setState(() => _foto.add(f));
      } else {
        final list = await FotoService.dariGaleri(sisa: sisa);
        if (list.isNotEmpty) setState(() => _foto.addAll(list));
      }
    } catch (e) {
      _pesan(pesanLaporanError(e));
    }
  }

  Future<void> _kirim() async {
    if (_kategori == null) {
      _pesan('Pilih kategori aduan terlebih dahulu.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (_foto.isEmpty) {
      _pesan('Sertakan minimal satu foto kondisi di lapangan.');
      return;
    }

    final lokasi = ref.read(lokasiFormProvider).valueOrNull;
    if (lokasi == null) {
      _pesan('Titik lokasi belum didapat. Tekan "Ambil ulang lokasi".');
      return;
    }

    final profil = ref.read(profilProvider).valueOrNull;

    final hasil = await ref.read(kirimAduanControllerProvider.notifier).kirim(
          kategoriId: _kategori!.id,
          judul: _judulCtrl.text,
          deskripsi: _deskripsiCtrl.text,
          lokasi: lokasi,
          foto: _foto,
          alamatKejadian: _alamatCtrl.text,
          desaId: profil?.desaId,
          kecamatanId: profil?.kecamatanId,
          anonim: _sembunyikanIdentitas,
        );

    if (!mounted) return;
    final galat = ref.read(kirimAduanControllerProvider).error;
    if (hasil == null) {
      _pesan(galat == null ? 'Aduan gagal dikirim.' : pesanLaporanError(galat));
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _DialogTerkirim(nomor: hasil.nomorTiket),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final sedangKirim = ref.watch(kirimAduanControllerProvider).isLoading;
    final lokasiAsync = ref.watch(lokasiFormProvider);
    final kategoriAsync = ref.watch(kategoriListProvider);

    // Alamat kejadian terisi awal dari pembacaan balik koordinat,
    // lalu boleh dibetulkan warga.
    ref.listen(lokasiFormProvider, (_, next) {
      final titik = next.valueOrNull;
      if (titik?.alamat != null && !_alamatDisunting && _alamatCtrl.text.isEmpty) {
        _alamatCtrl.text = titik!.alamat!;
        _alamatDisunting = false;
      }
    });

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppTheme.teks,
        title: const Text(
          'Buat Pengaduan',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.latarLembut),
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                _KartuSeksi(
                  judul: 'Kategori aduan',
                  ikon: Icons.category_outlined,
                  warna: _aksen,
                  anak: _PilihKategori(
                    async: kategoriAsync,
                    terpilih: _kategori,
                    aktif: !sedangKirim,
                    onPilih: (k) => setState(() => _kategori = k),
                    onCoba: () => ref.invalidate(kategoriListProvider),
                  ),
                ),
                const SizedBox(height: 14),

                _KartuSeksi(
                  judul: 'Sembunyikan identitas',
                  ikon: Icons.visibility_off_outlined,
                  warna: AppTheme.ungu,
                  anak: _SaklarAnonim(
                    nilai: _sembunyikanIdentitas,
                    aktif: !sedangKirim,
                    onUbah: (v) => setState(() => _sembunyikanIdentitas = v),
                  ),
                ),
                const SizedBox(height: 14),

                _KartuSeksi(
                  judul: 'Judul Aduan Warga',
                  ikon: Icons.title_outlined,
                  warna: AppTheme.primerTerang,
                  anak: TextFormField(
                    controller: _judulCtrl,
                    enabled: !sedangKirim,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: 90,
                    decoration: _dekor(
                      'Tulis singkat, mis. "Lampu jalan mati di Jl. Sudirman"',
                    ),
                    validator: (v) => (v == null || v.trim().length < 5)
                        ? 'Judul minimal 5 huruf'
                        : null,
                  ),
                ),
                const SizedBox(height: 14),

                _KartuSeksi(
                  judul: 'Uraian aduan',
                  ikon: Icons.notes_outlined,
                  warna: AppTheme.hijau,
                  catatan: _kategori?.contoh,
                  anak: TextFormField(
                    controller: _deskripsiCtrl,
                    enabled: !sedangKirim,
                    textCapitalization: TextCapitalization.sentences,
                    minLines: 4,
                    maxLines: 8,
                    decoration: _dekor(
                      'Jelaskan apa yang terjadi, sejak kapan, dan dampaknya.',
                    ),
                    validator: (v) => (v == null || v.trim().length < 10)
                        ? 'Uraian minimal 10 huruf'
                        : null,
                  ),
                ),
                const SizedBox(height: 14),

                _KartuSeksi(
                  judul: 'Alamat kejadian',
                  ikon: Icons.home_work_outlined,
                  warna: AppTheme.emasTua,
                  catatan: 'Tambahkan nama dusun, patokan rumah, atau nomor '
                      'tiang listrik agar petugas mudah menemukannya.',
                  anak: TextFormField(
                    controller: _alamatCtrl,
                    enabled: !sedangKirim,
                    textCapitalization: TextCapitalization.words,
                    minLines: 2,
                    maxLines: 3,
                    decoration: _dekor('Jalan, dusun/lingkungan, desa/kelurahan'),
                    validator: (v) => (v == null || v.trim().length < 5)
                        ? 'Alamat kejadian wajib diisi'
                        : null,
                  ),
                ),
                const SizedBox(height: 14),

                _KartuSeksi(
                  judul: 'Foto kondisi',
                  ikon: Icons.photo_camera_outlined,
                  warna: AppTheme.primer,
                  catatan: 'Maksimal ${FotoService.maksFoto} foto.',
                  anak: _PetakFoto(
                    foto: _foto,
                    aktif: !sedangKirim,
                    onKamera: () => _tambahFoto(true),
                    onGaleri: () => _tambahFoto(false),
                    onHapus: (i) => setState(() => _foto.removeAt(i)),
                  ),
                ),
                const SizedBox(height: 14),

                _KartuSeksi(
                  judul: 'Titik lokasi',
                  ikon: Icons.my_location_outlined,
                  warna: AppTheme.merah,
                  anak: _PanelLokasi(
                    async: lokasiAsync,
                    aktif: !sedangKirim,
                    onAmbilUlang: () =>
                        ref.read(lokasiFormProvider.notifier).ambilUlang(),
                  ),
                ),
                const SizedBox(height: 26),

                _TombolKirim(
                  sedang: sedangKirim,
                  warna: _aksen,
                  onTekan: _kirim,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Aduan Anda masuk ke Dinas Kominfo lalu diteruskan ke '
                  'instansi yang menangani.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: AppTheme.teksLembut,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _dekor(String petunjuk) => InputDecoration(
        hintText: petunjuk,
        hintStyle: const TextStyle(fontSize: 13.5, color: Color(0xFF9AA8BA)),
        counterText: '',
        filled: true,
        fillColor: const Color(0xFFF8FAFD),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusField),
          borderSide: const BorderSide(color: AppTheme.garis),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusField),
          borderSide: const BorderSide(color: AppTheme.garis),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusField),
          borderSide: BorderSide(color: _aksen, width: 1.6),
        ),
      );
}

// =====================================================================
// KARTU SEKSI — satu bagian satu kartu, bersudut membulat besar
// =====================================================================
class _KartuSeksi extends StatelessWidget {
  const _KartuSeksi({
    required this.judul,
    required this.ikon,
    required this.warna,
    required this.anak,
    this.catatan,
  });

  final String judul;
  final IconData ikon;
  final Color warna;
  final Widget anak;
  final String? catatan;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
        boxShadow: AppTheme.bayanganHalus,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: warna.withAlpha(28),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Icon(ikon, size: 18, color: warna),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  judul,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.teks,
                  ),
                ),
              ),
            ],
          ),
          if (catatan != null && catatan!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              catatan!,
              style: const TextStyle(
                fontSize: 11.8,
                height: 1.4,
                color: AppTheme.teksLembut,
              ),
            ),
          ],
          const SizedBox(height: 12),
          anak,
        ],
      ),
    );
  }
}

// =====================================================================
// KATEGORI — dropdown dari tabel kategori_laporan
// =====================================================================
class _PilihKategori extends StatelessWidget {
  const _PilihKategori({
    required this.async,
    required this.terpilih,
    required this.aktif,
    required this.onPilih,
    required this.onCoba,
  });

  final AsyncValue<List<KategoriLaporan>> async;
  final KategoriLaporan? terpilih;
  final bool aktif;
  final ValueChanged<KategoriLaporan?> onPilih;
  final VoidCallback onCoba;

  @override
  Widget build(BuildContext context) {
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          ),
        ),
      ),
      error: (e, _) => _GalatKategori(pesan: '$e', onCoba: onCoba),
      data: (list) {
        if (list.isEmpty) {
          return _GalatKategori(
            pesan: 'Belum ada kategori aduan yang aktif.',
            onCoba: onCoba,
          );
        }
        final ada = terpilih != null && list.any((k) => k.id == terpilih!.id);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              key: ValueKey('kat-${terpilih?.id}'),
              initialValue: ada ? terpilih!.id : null,
              isExpanded: true,
              borderRadius: BorderRadius.circular(AppTheme.radiusField),
              decoration: InputDecoration(
                hintText: 'Pilih kategori aduan',
                filled: true,
                fillColor: const Color(0xFFF8FAFD),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusField),
                  borderSide: const BorderSide(color: AppTheme.garis),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusField),
                  borderSide: const BorderSide(color: AppTheme.garis),
                ),
              ),
              items: [
                for (final k in list)
                  DropdownMenuItem(
                    value: k.id,
                    child: Row(
                      children: [
                        Icon(
                          ikonKategori(k.ikon, k.nama),
                          size: 19,
                          color: AppTheme.dariHex(k.warna, AppTheme.primer),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            k.nama,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              onChanged: !aktif
                  ? null
                  : (id) => onPilih(
                        id == null
                            ? null
                            : list.firstWhere((k) => k.id == id),
                      ),
            ),
            if (terpilih?.deskripsi != null &&
                terpilih!.deskripsi!.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                terpilih!.deskripsi!,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: AppTheme.teksLembut,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _GalatKategori extends StatelessWidget {
  const _GalatKategori({required this.pesan, required this.onCoba});
  final String pesan;
  final VoidCallback onCoba;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.merah.withAlpha(16),
        borderRadius: BorderRadius.circular(AppTheme.radiusField),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kategori tidak dapat dimuat.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.merah,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            pesan,
            style: const TextStyle(fontSize: 11.5, color: AppTheme.teksLembut),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onCoba,
            icon: const Icon(Icons.refresh, size: 17),
            label: const Text('Coba lagi'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// SAKLAR SEMBUNYIKAN IDENTITAS
// =====================================================================
class _SaklarAnonim extends StatelessWidget {
  const _SaklarAnonim({
    required this.nilai,
    required this.aktif,
    required this.onUbah,
  });

  final bool nilai;
  final bool aktif;
  final ValueChanged<bool> onUbah;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: nilai ? AppTheme.ungu.withAlpha(16) : const Color(0xFFF8FAFD),
        borderRadius: BorderRadius.circular(AppTheme.radiusField),
        border: Border.all(
          color: nilai ? AppTheme.ungu.withAlpha(60) : AppTheme.garis,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              nilai
                  ? 'Ya — nama dan nomor telepon Anda tidak ditampilkan kepada petugas.'
                  : 'Tidak — petugas yang menangani dapat melihat nama Anda.',
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: AppTheme.teks,
              ),
            ),
          ),
          Switch(
            value: nilai,
            activeThumbColor: AppTheme.ungu,
            onChanged: aktif ? onUbah : null,
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// FOTO
// =====================================================================
class _PetakFoto extends StatelessWidget {
  const _PetakFoto({
    required this.foto,
    required this.aktif,
    required this.onKamera,
    required this.onGaleri,
    required this.onHapus,
  });

  final List<FotoTerpilih> foto;
  final bool aktif;
  final VoidCallback onKamera;
  final VoidCallback onGaleri;
  final ValueChanged<int> onHapus;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (foto.isNotEmpty) ...[
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: foto.length,
              separatorBuilder: (_, _) => const SizedBox(width: 9),
              itemBuilder: (context, i) => Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.memory(
                      foto[i].bytes,
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 3,
                    right: 3,
                    child: InkWell(
                      onTap: aktif ? () => onHapus(i) : null,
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
          const SizedBox(height: 11),
        ],
        Row(
          children: [
            Expanded(
              child: _TombolLembut(
                ikon: Icons.photo_camera_outlined,
                label: 'Ambil foto',
                warna: AppTheme.primer,
                onTekan: aktif ? onKamera : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _TombolLembut(
                ikon: Icons.image_outlined,
                label: 'Pilih berkas',
                warna: AppTheme.primerTerang,
                onTekan: aktif ? onGaleri : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TombolLembut extends StatelessWidget {
  const _TombolLembut({
    required this.ikon,
    required this.label,
    required this.warna,
    required this.onTekan,
  });

  final IconData ikon;
  final String label;
  final Color warna;
  final VoidCallback? onTekan;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: warna.withAlpha(20),
      borderRadius: BorderRadius.circular(AppTheme.radiusField),
      child: InkWell(
        onTap: onTekan,
        borderRadius: BorderRadius.circular(AppTheme.radiusField),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(ikon, size: 18, color: warna),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: warna,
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

// =====================================================================
// LOKASI
// =====================================================================
class _PanelLokasi extends StatelessWidget {
  const _PanelLokasi({
    required this.async,
    required this.aktif,
    required this.onAmbilUlang,
  });

  final AsyncValue<TitikLokasi?> async;
  final bool aktif;
  final VoidCallback onAmbilUlang;

  @override
  Widget build(BuildContext context) {
    return async.when(
      loading: () => const Row(
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          ),
          SizedBox(width: 11),
          Text(
            'Mencari titik lokasi Anda…',
            style: TextStyle(fontSize: 13, color: AppTheme.teksLembut),
          ),
        ],
      ),
      error: (e, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            pesanLaporanError(e),
            style: const TextStyle(fontSize: 12.5, color: AppTheme.merah),
          ),
          const SizedBox(height: 9),
          _TombolLembut(
            ikon: Icons.refresh,
            label: 'Ambil ulang lokasi',
            warna: AppTheme.merah,
            onTekan: aktif ? onAmbilUlang : null,
          ),
        ],
      ),
      data: (titik) {
        if (titik == null) {
          return _TombolLembut(
            ikon: Icons.my_location,
            label: 'Ambil titik lokasi',
            warna: AppTheme.merah,
            onTekan: aktif ? onAmbilUlang : null,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFD),
                borderRadius: BorderRadius.circular(AppTheme.radiusField),
              ),
              child: Row(
                children: [
                  const Icon(Icons.place_outlined,
                      size: 18, color: AppTheme.merah),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titik.koordinat,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.teks,
                          ),
                        ),
                        if (titik.akurasiMeter != null)
                          Text(
                            'ketelitian ±${titik.akurasiMeter!.round()} m',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.teksLembut,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Ambil ulang lokasi',
                    onPressed: aktif ? onAmbilUlang : null,
                    icon: const Icon(Icons.refresh, size: 19),
                    color: AppTheme.primer,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

// =====================================================================
// TOMBOL KIRIM
// =====================================================================
class _TombolKirim extends StatelessWidget {
  const _TombolKirim({
    required this.sedang,
    required this.warna,
    required this.onTekan,
  });

  final bool sedang;
  final Color warna;
  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: warna.withAlpha(70),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: FilledButton.icon(
        onPressed: sedang ? null : onTekan,
        style: FilledButton.styleFrom(
          backgroundColor: warna,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
        ),
        icon: sedang
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.send_rounded, size: 20),
        label: Text(sedang ? 'Mengirim…' : 'Kirim Pengaduan'),
      ),
    );
  }
}

// =====================================================================
// DIALOG BERHASIL
// =====================================================================
class _DialogTerkirim extends StatelessWidget {
  const _DialogTerkirim({this.nomor});
  final String? nomor;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusKartu),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppTheme.hijauMuda,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.check_rounded,
                  size: 34, color: AppTheme.hijau),
            ),
            const SizedBox(height: 16),
            const Text(
              'Pengaduan terkirim',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppTheme.teks,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              nomor == null
                  ? 'Aduan Anda sudah masuk ke Dinas Kominfo.'
                  : 'Nomor tiket Anda:\n$nomor',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: AppTheme.teksLembut,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primer,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Selesai'),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> bukaFormAduan(BuildContext context, [KategoriLaporan? kategori]) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => FormAduanPage(kategoriAwal: kategori),
    ),
  );
}
