// lib/features/dashboard/presentation/widgets/crud_widgets.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/foto_service.dart';
import '../../../../shared/theme/app_theme.dart';
import '../providers/crud_providers.dart';

// ============================================================
// KERANGKA HALAMAN CRUD
// ============================================================
class HalamanCrud extends StatelessWidget {
  const HalamanCrud({
    super.key,
    required this.judul,
    required this.anak,
    this.catatan,
    this.onTambah,
    this.labelTambah = 'Tambah',
    this.aksiAppBar,
  });

  final String judul;
  final String? catatan;
  final Widget anak;
  final VoidCallback? onTambah;
  final String labelTambah;
  final List<Widget>? aksiAppBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.latar,
      appBar: AppBar(title: Text(judul), actions: aksiAppBar),
      // Kiri bawah: sudut kanan bawah tertutup badge Netlify.
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: onTambah == null
          ? null
          : FloatingActionButton.extended(
              onPressed: onTambah,
              icon: const Icon(Icons.add),
              label: Text(labelTambah),
            ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (catatan != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Text(
                    catatan!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.teksLembut,
                    ),
                  ),
                ),
              Expanded(child: anak),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pembungkus daftar dengan penanganan loading/error/kosong.
class DaftarAsync<T> extends StatelessWidget {
  const DaftarAsync({
    super.key,
    required this.async,
    required this.bangun,
    required this.pesanKosong,
    this.onSegarkan,
  });

  final AsyncValue<List<T>> async;
  final Widget Function(List<T>) bangun;
  final String pesanKosong;
  final Future<void> Function()? onSegarkan;

  @override
  Widget build(BuildContext context) {
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(
            pesanCrudError(e),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.merah),
          ),
        ),
      ),
      data: (list) {
        if (list.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                pesanKosong,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.teksLembut),
              ),
            ),
          );
        }
        final isi = bangun(list);
        if (onSegarkan == null) return isi;
        return RefreshIndicator(onRefresh: onSegarkan!, child: isi);
      },
    );
  }
}

// ============================================================
// KARTU BARIS DAFTAR
// ============================================================
class KartuBaris extends StatelessWidget {
  const KartuBaris({
    super.key,
    required this.judul,
    this.subjudul,
    this.keterangan,
    this.ikon,
    this.warna = AppTheme.primer,
    this.gambarUrl,
    this.badge,
    this.aktif = true,
    this.onUbah,
    this.onToggleAktif,
    this.onHapus,
    this.aksiTambahan,
  });

  final String judul;
  final String? subjudul;
  final String? keterangan;
  final IconData? ikon;
  final Color warna;
  final String? gambarUrl;
  final Widget? badge;
  final bool aktif;
  final VoidCallback? onUbah;
  final ValueChanged<bool>? onToggleAktif;
  final VoidCallback? onHapus;
  final List<PopupMenuEntry<String>>? aksiTambahan;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: aktif ? 1 : 0.55,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.kartu,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppTheme.bayangan,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 46,
                height: 46,
                child: gambarUrl != null && gambarUrl!.isNotEmpty
                    ? Image.network(
                        gambarUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _kotakIkon(),
                      )
                    : _kotakIkon(),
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
                          judul,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.teks,
                            height: 1.25,
                          ),
                        ),
                      ),
                      ?badge,
                    ],
                  ),
                  if (subjudul != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      subjudul!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.teksLembut,
                      ),
                    ),
                  ],
                  if (keterangan != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      keterangan!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.teksLembut,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Kelola',
              onSelected: (v) {
                switch (v) {
                  case 'ubah':
                    onUbah?.call();
                  case 'aktif':
                    onToggleAktif?.call(!aktif);
                  case 'hapus':
                    onHapus?.call();
                }
              },
              itemBuilder: (_) => [
                if (onUbah != null)
                  const PopupMenuItem(value: 'ubah', child: Text('Ubah')),
                if (onToggleAktif != null)
                  PopupMenuItem(
                    value: 'aktif',
                    child: Text(aktif ? 'Nonaktifkan' : 'Aktifkan'),
                  ),
                ...?aksiTambahan,
                if (onHapus != null)
                  const PopupMenuItem(
                    value: 'hapus',
                    child: Text(
                      'Hapus',
                      style: TextStyle(color: AppTheme.merah),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _kotakIkon() => Container(
        color: warna.withAlpha(30),
        alignment: Alignment.center,
        child: Icon(ikon ?? Icons.folder_outlined, color: warna, size: 22),
      );
}

// ============================================================
// DIALOG FORM
// ============================================================
class DialogForm extends StatelessWidget {
  const DialogForm({
    super.key,
    required this.judul,
    required this.isi,
    required this.onSimpan,
    this.sedangSimpan = false,
    this.labelSimpan = 'Simpan',
    this.lebarMaks = 520,
  });

  final String judul;
  final Widget isi;
  final VoidCallback onSimpan;
  final bool sedangSimpan;
  final String labelSimpan;
  final double lebarMaks;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: lebarMaks, maxHeight: 660),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: Text(judul),
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  onPressed:
                      sedangSimpan ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: isi,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              child: ElevatedButton.icon(
                onPressed: sedangSimpan ? null : onSimpan,
                icon: sedangSimpan
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check),
                label: Text(sedangSimpan ? 'Menyimpan…' : labelSimpan),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// TextFormField ringkas dengan label dan validator opsional.
class Isian extends StatelessWidget {
  const Isian({
    super.key,
    required this.ctrl,
    required this.label,
    this.wajib = false,
    this.baris = 1,
    this.hint,
    this.ikon,
    this.tipe,
    this.aktif = true,
    this.bantuan,
  });

  final TextEditingController ctrl;
  final String label;
  final bool wajib;
  final int baris;
  final String? hint;
  final IconData? ikon;
  final TextInputType? tipe;
  final bool aktif;
  final String? bantuan;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
        enabled: aktif,
        maxLines: baris,
        minLines: baris > 1 ? 2 : 1,
        keyboardType: tipe,
        decoration: InputDecoration(
          labelText: wajib ? '$label *' : label,
          hintText: hint,
          helperText: bantuan,
          prefixIcon: ikon == null ? null : Icon(ikon),
        ),
        validator: wajib
            ? (v) => (v ?? '').trim().isEmpty ? '$label wajib diisi' : null
            : null,
      ),
    );
  }
}

// ============================================================
// PEMILIH GAMBAR (unggah ke Supabase Storage)
// ============================================================
class PemilihGambar extends ConsumerStatefulWidget {
  const PemilihGambar({
    super.key,
    required this.label,
    required this.bucket,
    required this.folder,
    required this.url,
    required this.onUrl,
    this.tinggi = 96,
  });

  final String label;
  final String bucket;
  final String folder;
  final String? url;
  final ValueChanged<String?> onUrl;
  final double tinggi;

  @override
  ConsumerState<PemilihGambar> createState() => _PemilihGambarState();
}

class _PemilihGambarState extends ConsumerState<PemilihGambar> {
  bool _sibuk = false;

  Future<void> _pilih(bool kamera) async {
    setState(() => _sibuk = true);
    try {
      final foto = kamera
          ? await FotoService.dariKamera()
          : (await FotoService.dariGaleri(sisa: 1)).firstOrNull;
      if (foto == null) return;
      final url = await ref.read(crudRepositoryProvider).unggahGambar(
            bucket: widget.bucket,
            folder: widget.folder,
            foto: foto,
          );
      widget.onUrl(url);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.merah,
            content: Text('Gagal mengunggah: ${pesanCrudError(e)}'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ada = widget.url != null && widget.url!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.teks,
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Container(
                width: widget.tinggi,
                height: widget.tinggi,
                decoration: BoxDecoration(
                  color: AppTheme.primerMuda,
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.center,
                child: _sibuk
                    ? const CircularProgressIndicator(strokeWidth: 2.4)
                    : ada
                        ? Image.network(
                            widget.url!,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.broken_image_outlined,
                              color: AppTheme.primer,
                            ),
                          )
                        : const Icon(
                            Icons.image_outlined,
                            color: AppTheme.primer,
                          ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _sibuk ? null : () => _pilih(false),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text('Pilih dari galeri'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _sibuk ? null : () => _pilih(true),
                      icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: const Text('Ambil foto'),
                    ),
                    if (ada) ...[
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: _sibuk ? null : () => widget.onUrl(null),
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.merah,
                        ),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Hapus gambar'),
                      ),
                    ],
                  ],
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
// UTILITAS
// ============================================================
Future<bool> konfirmasiHapus(BuildContext context, String nama) async {
  final ya = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus data?'),
      content: Text(
        '"$nama" akan dihapus permanen. Data yang sudah dipakai transaksi '
        'sebaiknya dinonaktifkan saja.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Hapus', style: TextStyle(color: AppTheme.merah)),
        ),
      ],
    ),
  );
  return ya ?? false;
}

void pesanCrud(BuildContext context, String teks, {bool galat = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(teks),
      backgroundColor: galat ? AppTheme.merah : AppTheme.hijau,
    ),
  );
}
