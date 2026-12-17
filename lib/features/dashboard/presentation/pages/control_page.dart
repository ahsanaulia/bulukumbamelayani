// lib/features/dashboard/presentation/pages/control_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../auth/domain/entities/app_role.dart';
import '../../../auth/domain/entities/profil.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../chat/presentation/widgets/tombol_hubungi_laporan.dart';
import '../../../laporan/data/laporan_models.dart';
import '../../../laporan/presentation/providers/laporan_providers.dart';
import '../../../master/presentation/providers/master_providers.dart';
import '../providers/monitor_providers.dart';
import '../widgets/monitor_widgets.dart';
import 'form_penyelesaian_kantor_page.dart';

/// Laporan yang sedang dibuka pada panel kanan (layar lebar).
final laporanTerpilihProvider = StateProvider<String?>((ref) => null);

class ControlPage extends ConsumerWidget {
  const ControlPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(roleProvider) ?? AppRole.adminOpd;
    final lebar = layarLebar(context);
    final terpilih = ref.watch(laporanTerpilihProvider);

    final daftar = _antrian(ref, role);

    final panelDaftar = _DaftarKontrol(
      daftar: daftar,
      role: role,
      terpilih: terpilih,
      onPilih: (l) {
        if (lebar) {
          ref.read(laporanTerpilihProvider.notifier).state = l.id;
        } else {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                appBar: AppBar(title: Text(l.nomorTiket ?? 'Detail Aduan')),
                body: PanelKontrol(laporanId: l.id),
              ),
            ),
          );
        }
      },
    );

    if (!lebar) return panelDaftar;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 400, child: panelDaftar),
        const VerticalDivider(width: 1),
        Expanded(
          child: terpilih == null
              ? const PesanKosongMonitor(
                  ikon: Icons.touch_app_outlined,
                  judul: 'Pilih satu aduan',
                  catatan: 'Detail, verifikasi, dan penugasan petugas '
                      'akan tampil di panel ini.',
                )
              : PanelKontrol(laporanId: terpilih),
        ),
      ],
    );
  }

  /// Antrian kerja sesuai peran.
  List<Laporan> _antrian(WidgetRef ref, AppRole role) {
    final list = ref.watch(laporanTersaringProvider);
    // KOMINFO memverifikasi lebih dulu, lalu sisanya menyusul.
    final bobot = <String, int>{
      'diterima': 0,
      'menunggu_verifikasi': 0,
      'diteruskan': 1,
      'dikerjakan': 2,
      'diproses': 2,
      'ditangguhkan': 3,
      'selesai': 4,
      'ditolak': 5,
      'dibatalkan': 6,
    };
    final salinan = [...list];
    salinan.sort((a, b) {
      final ba = bobot[a.status] ?? 9;
      final bb = bobot[b.status] ?? 9;
      if (ba != bb) return ba.compareTo(bb);
      // darurat naik ke atas
      const p = {'darurat': 0, 'penting': 1, 'umum': 2};
      final pa = p[a.prioritas] ?? 3;
      final pb = p[b.prioritas] ?? 3;
      if (pa != pb) return pa.compareTo(pb);
      return b.createdAt.compareTo(a.createdAt);
    });
    return salinan;
  }
}

// ============================================================
// DAFTAR ANTRIAN
// ============================================================
class _DaftarKontrol extends ConsumerWidget {
  const _DaftarKontrol({
    required this.daftar,
    required this.role,
    required this.onPilih,
    this.terpilih,
  });

  final List<Laporan> daftar;
  final AppRole role;
  final String? terpilih;
  final void Function(Laporan) onPilih;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foto = ref.watch(fotoUtamaMonitorProvider).valueOrNull ?? const {};
    final ringkasan = ref.watch(ringkasanProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                role.lintasOpd
                    ? 'Disposisi aduan ke SKPD'
                    : 'Terima aduan & tugaskan petugas',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.teks,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                role.lintasOpd
                    ? '${ref.watch(jumlahMenungguDisposisiProvider)} menunggu disposisi · '
                        '${ringkasan.diteruskan} sudah di OPD · '
                        '${ringkasan.dikerjakan} sedang dikerjakan'
                    : '${ringkasan.diteruskan} belum ditugaskan · '
                        '${ringkasan.dikerjakan} sedang dikerjakan · '
                        '${ringkasan.ditangguhkan} ditangguhkan',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppTheme.teksLembut,
                ),
              ),
              const SizedBox(height: 12),
              FilterMonitor(pakaiDropdownOpd: role.lintasOpd),
            ],
          ),
        ),
        Expanded(
          child: daftar.isEmpty
              ? const PesanKosongMonitor(
                  ikon: Icons.inbox_outlined,
                  judul: 'Tidak ada aduan',
                  catatan: 'Belum ada aduan yang cocok dengan filter saat ini.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: daftar.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 9),
                  itemBuilder: (context, i) {
                    final l = daftar[i];
                    final aktif = l.id == terpilih;
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: aktif ? AppTheme.primer : Colors.transparent,
                          width: 1.6,
                        ),
                      ),
                      child: BarisLaporanMonitor(
                        laporan: l,
                        fotoUrl: foto[l.id],
                        tampilkanOpd: role.lintasOpd,
                        onTap: () => onPilih(l),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// ============================================================
// PANEL TINDAKAN — dipakai sebagai HALAMAN PENUH (bukan panel kanan)
// ============================================================
class PanelKontrol extends ConsumerWidget {
  const PanelKontrol({super.key, required this.laporanId});

  final String laporanId;

  Laporan? _cari(WidgetRef ref) {
    final semua = ref.watch(laporanMonitorProvider).valueOrNull ?? const [];
    for (final l in semua) {
      if (l.id == laporanId) return l;
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final laporan = _cari(ref);
    if (laporan == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final role = ref.watch(roleProvider) ?? AppRole.adminOpd;
    final foto =
        ref.watch(fotoLaporanMonitorProvider(laporanId)).valueOrNull ?? const [];
    final kategori = ref.watch(kategoriDariIdProvider(laporan.kategoriId));
    final opdList = ref.watch(opdListProvider).valueOrNull ?? const [];
    final opd = opdList.where((o) => o.id == laporan.opdId);
    final namaOpd = laporan.opdId == null
        ? 'Menunggu disposisi Dinas Kominfo'
        : (opd.isEmpty ? '-' : (opd.first.singkatan ?? opd.first.nama));
    final sedangProses = ref.watch(aksiMonitorProvider).isLoading;
    final namaPelapor =
        (ref.watch(pelaporLaporanProvider(laporan.id)).valueOrNull?['pelapor_nama']
                as String?)
            ?.trim();

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            BadgeKecil(
              teks: AppTheme.labelStatus(laporan.status),
              warna: AppTheme.warnaStatus(laporan.status),
            ),
            if (laporan.isAnonim)
              const BadgeKecil(
                teks: 'IDENTITAS DISEMBUNYIKAN',
                warna: AppTheme.ungu,
                padat: true,
              ),
            if (laporan.diselesaikanDiKantor)
              const BadgeKecil(
                teks: 'DISELESAIKAN DI KANTOR',
                warna: AppTheme.primerTerang,
                padat: true,
              ),
            BadgeVerifikasi(terverifikasi: laporan.approvedKominfo),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          laporan.judul,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            height: 1.3,
            color: AppTheme.teks,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          '${laporan.nomorTiket ?? '-'} · '
          '${kategori?.nama ?? laporan.kategoriNama ?? 'Aduan'} · $namaOpd',
          style: const TextStyle(fontSize: 12, color: AppTheme.teksLembut),
        ),
        Text(
          'Masuk ${tanggalJamIndo(laporan.createdAt)}',
          style: const TextStyle(fontSize: 12, color: AppTheme.teksLembut),
        ),
        const SizedBox(height: 16),
        Text(
          laporan.deskripsi,
          style: const TextStyle(fontSize: 14.5, height: 1.6),
        ),
        const SizedBox(height: 16),
        if (foto.isNotEmpty)
          SizedBox(
            height: 130,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: foto.length,
              separatorBuilder: (_, _) => const SizedBox(width: 9),
              itemBuilder: (context, i) => ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  foto[i],
                  width: 170,
                  height: 130,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 170,
                    color: AppTheme.primerMuda,
                    child: const Icon(Icons.broken_image_outlined),
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),

        // ---------------- IDENTITAS PELAPOR ----------------
        _KartuPelapor(laporan: laporan),
        const SizedBox(height: 14),

        if (role == AppRole.adminOpd) ...[
          TombolHubungiLaporan(
            laporanId: laporan.id,
            jenis: 'opd_warga',
            label: 'Chat dengan pelapor',
            judul: (namaPelapor == null || namaPelapor.isEmpty)
                ? 'Pelapor'
                : namaPelapor,
            keterangan: laporan.nomorTiket,
          ),
          const SizedBox(height: 14),
        ],

        _BarisInfo(
          ikon: Icons.place_outlined,
          judul: laporan.alamatLokasi ?? 'Titik lokasi aduan',
          isi: laporan.akurasiMeter == null
              ? laporan.koordinat
              : '${laporan.koordinat} · ±${laporan.akurasiMeter!.round()} m',
        ),
        if (laporan.batasSlaAt != null)
          _BarisInfo(
            ikon: Icons.schedule,
            judul: 'Batas waktu penyelesaian',
            isi: tanggalJamIndo(laporan.batasSlaAt),
          ),
        if (laporan.alasanPenolakan != null)
          _BarisInfo(
            ikon: Icons.block,
            judul: 'Alasan penolakan',
            isi: laporan.alasanPenolakan!,
            warna: AppTheme.merah,
          ),
        if (laporan.ditangguhkan)
          _BarisInfo(
            ikon: Icons.pause_circle_outline,
            judul: 'Alasan penangguhan',
            isi: laporan.alasanPenangguhan ?? '-',
            warna: AppTheme.emasTua,
          ),

        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 12),

        // ---------------- TINDAKAN ----------------
        if (role.hanyaBaca)
          const _Catatan(
            'Akun Bupati bersifat hanya baca. Tindakan disposisi dan '
            'penanganan dilakukan admin Dinas Kominfo dan admin OPD.',
          )
        else if (role == AppRole.adminUtama) ...[
          if (laporan.menungguDisposisi) ...[
            _TindakanTeruskan(laporan: laporan, sedangProses: sedangProses),
            const SizedBox(height: 16),
            _TindakanTolak(laporan: laporan, sedangProses: sedangProses),
          ] else ...[
            _TindakanVerifikasi(laporan: laporan, sedangProses: sedangProses),
            const SizedBox(height: 16),
            _TindakanAlihOpd(laporan: laporan, sedangProses: sedangProses),
            const SizedBox(height: 16),
            _TimRingkas(laporanId: laporan.id),
            const SizedBox(height: 12),
            const _Catatan(
              'Penugasan pegawai pelaksana adalah kewenangan admin OPD. '
              'Dinas Kominfo tidak menangani aduan atas nama dinasnya sendiri.',
            ),
          ],
        ] else if (role == AppRole.adminOpd) ...[
          if (laporan.tertutup)
            const _Catatan('Aduan ini sudah tertutup.')
          else
            _TindakanPenanganan(laporan: laporan, sedangProses: sedangProses),
        ],
      ],
    );
  }
}

// ============================================================
// IDENTITAS PELAPOR
// ============================================================
class _KartuPelapor extends ConsumerWidget {
  const _KartuPelapor({required this.laporan});
  final Laporan laporan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(pelaporLaporanProvider(laporan.id)).valueOrNull;
    final nama = data?['pelapor_nama'] as String?;
    final hp = data?['pelapor_hp'] as String?;
    final alamat = data?['pelapor_alamat'] as String?;
    final nik = data?['pelapor_nik'] as String?;

    final tersedia = nama != null && nama.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.person_outline, size: 18, color: AppTheme.primer),
              const SizedBox(width: 8),
              const Text(
                'IDENTITAS PELAPOR',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: AppTheme.primer,
                ),
              ),
              const Spacer(),
              if (laporan.isAnonim)
                const Text(
                  'disembunyikan dari petugas',
                  style: TextStyle(fontSize: 10.5, color: AppTheme.ungu),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (!tersedia)
            const Text(
              'Identitas pelapor belum dapat dimuat.',
              style: TextStyle(fontSize: 12.5, color: AppTheme.teksLembut),
            )
          else ...[
            Text(
              nama,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.teks,
              ),
            ),
            const SizedBox(height: 4),
            if (nik != null && nik.trim().isNotEmpty)
              _barisKecil(Icons.badge_outlined, 'NIK $nik'),
            if (hp != null && hp.trim().isNotEmpty)
              _barisKecil(Icons.phone_outlined, hp),
            if (alamat != null && alamat.trim().isNotEmpty)
              _barisKecil(Icons.home_outlined, alamat),
          ],
        ],
      ),
    );
  }

  Widget _barisKecil(IconData ikon, String teks) => Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(ikon, size: 15, color: AppTheme.teksLembut),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                teks,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  color: AppTheme.teks,
                ),
              ),
            ),
          ],
        ),
      );
}

// ============================================================
// KOMINFO — TERUSKAN KE OPD (pilih OPD dulu, lalu tombol)
// ============================================================
class _TindakanTeruskan extends ConsumerStatefulWidget {
  const _TindakanTeruskan({required this.laporan, required this.sedangProses});

  final Laporan laporan;
  final bool sedangProses;

  @override
  ConsumerState<_TindakanTeruskan> createState() => _TindakanTeruskanState();
}

class _TindakanTeruskanState extends ConsumerState<_TindakanTeruskan> {
  String? _opdId;
  final _catatan = TextEditingController();

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (_opdId == null) {
      pesanMonitor(context, 'Pilih SKPD tujuan terlebih dahulu.', galat: true);
      return;
    }
    final ok = await ref.read(aksiMonitorProvider.notifier).disposisi(
          widget.laporan.id,
          _opdId!,
          catatan: _catatan.text.trim().isEmpty ? null : _catatan.text.trim(),
        );
    if (!mounted) return;
    final e = ref.read(aksiMonitorProvider).error;
    pesanMonitor(
      context,
      ok
          ? 'Aduan diteruskan ke SKPD terkait.'
          : (e == null ? 'Gagal meneruskan aduan.' : pesanMonitorError(e)),
      galat: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final opdList = (ref.watch(opdListProvider).valueOrNull ?? const [])
        .where((o) => !o.isKominfo)
        .toList();

    return Panel(
      judul: 'Teruskan ke OPD',
      catatan: 'Pilih SKPD yang berwenang menangani aduan ini.',
      anak: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            key: ValueKey('disposisi-$_opdId'),
            initialValue: _opdId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'SKPD tujuan',
              prefixIcon: Icon(Icons.apartment_outlined),
              isDense: true,
            ),
            items: [
              for (final o in opdList)
                DropdownMenuItem(
                  value: o.id,
                  child: Text(o.nama, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: widget.sedangProses
                ? null
                : (v) => setState(() => _opdId = v),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _catatan,
            enabled: !widget.sedangProses,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Catatan untuk SKPD (opsional)',
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: widget.sedangProses ? null : _kirim,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primer,
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.send_outlined, size: 19),
            label: const Text('Teruskan ke OPD terkait'),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// KOMINFO — TOLAK (hanya sebelum aduan diteruskan)
// ============================================================
class _TindakanTolak extends ConsumerStatefulWidget {
  const _TindakanTolak({required this.laporan, required this.sedangProses});

  final Laporan laporan;
  final bool sedangProses;

  @override
  ConsumerState<_TindakanTolak> createState() => _TindakanTolakState();
}

class _TindakanTolakState extends ConsumerState<_TindakanTolak> {
  final _alasan = TextEditingController();

  @override
  void dispose() {
    _alasan.dispose();
    super.dispose();
  }

  Future<void> _tolak() async {
    final alasan = _alasan.text.trim();
    if (alasan.length < 5) {
      pesanMonitor(context, 'Tuliskan alasan penolakan.', galat: true);
      return;
    }
    final ok = await ref
        .read(aksiMonitorProvider.notifier)
        .tolak(widget.laporan.id, alasan);
    if (!mounted) return;
    final e = ref.read(aksiMonitorProvider).error;
    pesanMonitor(
      context,
      ok
          ? 'Aduan ditolak.'
          : (e == null ? 'Gagal menolak aduan.' : pesanMonitorError(e)),
      galat: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Panel(
      judul: 'Tolak aduan',
      catatan: 'Hanya dapat dilakukan sebelum aduan diteruskan ke OPD.',
      anak: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _alasan,
            enabled: !widget.sedangProses,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Alasan penolakan',
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: widget.sedangProses ? null : _tolak,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.merah,
              side: const BorderSide(color: AppTheme.merah),
              minimumSize: const Size.fromHeight(46),
            ),
            icon: const Icon(Icons.block, size: 18),
            label: const Text('Tolak aduan'),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// KOMINFO — VERIFIKASI (stempel mutu) & ALIH OPD
// ============================================================
class _TindakanVerifikasi extends ConsumerWidget {
  const _TindakanVerifikasi({
    required this.laporan,
    required this.sedangProses,
  });

  final Laporan laporan;
  final bool sedangProses;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (laporan.approvedKominfo) return const SizedBox.shrink();

    return Panel(
      judul: 'Verifikasi Dinas Kominfo',
      catatan: 'Stempel mutu. Aduan sudah berada di OPD tujuan.',
      anak: FilledButton.icon(
        onPressed: sedangProses
            ? null
            : () async {
                final ok = await ref
                    .read(aksiMonitorProvider.notifier)
                    .setujui(laporan.id);
                if (!context.mounted) return;
                pesanMonitor(
                  context,
                  ok ? 'Aduan diverifikasi.' : 'Gagal memverifikasi aduan.',
                  galat: !ok,
                );
              },
        style: FilledButton.styleFrom(
          backgroundColor: AppTheme.primer,
          minimumSize: const Size.fromHeight(46),
        ),
        icon: const Icon(Icons.verified_outlined, size: 19),
        label: const Text('Setujui'),
      ),
    );
  }
}

class _TindakanAlihOpd extends ConsumerWidget {
  const _TindakanAlihOpd({required this.laporan, required this.sedangProses});

  final Laporan laporan;
  final bool sedangProses;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opdList = (ref.watch(opdListProvider).valueOrNull ?? const [])
        .where((o) => !o.isKominfo)
        .toList();

    return Panel(
      judul: 'Alihkan ke OPD lain',
      catatan: 'Pakai bila aduan salah sasaran. Penugasan pegawai direset.',
      anak: DropdownButtonFormField<String>(
        key: ValueKey('alih-${laporan.opdId}'),
        initialValue: laporan.opdId,
        isExpanded: true,
        decoration: const InputDecoration(isDense: true),
        items: [
          for (final o in opdList)
            DropdownMenuItem(
              value: o.id,
              child: Text(o.nama, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: sedangProses
            ? null
            : (v) async {
                if (v == null || v == laporan.opdId) return;
                final ok = await ref
                    .read(aksiMonitorProvider.notifier)
                    .alihkanOpd(laporan.id, v);
                if (!context.mounted) return;
                pesanMonitor(
                  context,
                  ok ? 'Aduan dialihkan.' : 'Gagal mengalihkan aduan.',
                  galat: !ok,
                );
              },
      ),
    );
  }
}

// ============================================================
// ADMIN OPD — PENANGANAN
//   a. penugasan tim (boleh lebih dari satu pegawai)
//   b. penyelesaian di kantor
//   c. tangguhkan + alasan
// ============================================================
class _TindakanPenanganan extends ConsumerStatefulWidget {
  const _TindakanPenanganan({
    required this.laporan,
    required this.sedangProses,
  });

  final Laporan laporan;
  final bool sedangProses;

  @override
  ConsumerState<_TindakanPenanganan> createState() =>
      _TindakanPenangananState();
}

class _TindakanPenangananState extends ConsumerState<_TindakanPenanganan> {
  final Set<String> _pilihan = {};
  bool _terisiAwal = false;

  Future<void> _tugaskan() async {
    if (_pilihan.isEmpty) {
      pesanMonitor(context, 'Pilih minimal satu pegawai.', galat: true);
      return;
    }
    final ok = await ref
        .read(aksiMonitorProvider.notifier)
        .tugaskanTim(widget.laporan.id, _pilihan.toList());
    if (!mounted) return;
    final e = ref.read(aksiMonitorProvider).error;
    pesanMonitor(
      context,
      ok
          ? 'Penugasan tersimpan.'
          : (e == null ? 'Gagal menugaskan.' : pesanMonitorError(e)),
      galat: !ok,
    );
  }

  Future<void> _diKantor() async {
    final opdList = ref.read(opdListProvider).valueOrNull ?? const [];
    final opdId = widget.laporan.opdId;
    final cocok = opdList.where((o) => o.id == opdId);
    final selesai = await bukaFormPenyelesaianKantor(
      context,
      laporan: widget.laporan,
      opd: cocok.isEmpty ? null : cocok.first,
    );
    if (selesai == true && mounted) setState(_pilihan.clear);
  }

  Future<void> _tangguhkan() async {
    final alasan = await _tanyaAlasan(context);
    if (alasan == null || !mounted) return;
    final ok = await ref
        .read(aksiMonitorProvider.notifier)
        .tangguhkan(widget.laporan.id, alasan);
    if (!mounted) return;
    final e = ref.read(aksiMonitorProvider).error;
    pesanMonitor(
      context,
      ok
          ? 'Aduan ditangguhkan. Alasannya ditampilkan kepada warga.'
          : (e == null ? 'Gagal menangguhkan.' : pesanMonitorError(e)),
      galat: !ok,
    );
  }

  Future<void> _buka() async {
    final ok = await ref
        .read(aksiMonitorProvider.notifier)
        .bukaPenangguhan(widget.laporan.id);
    if (!mounted) return;
    pesanMonitor(
      context,
      ok
          ? 'Penangguhan dibuka. Batas waktu digeser sepanjang masa tangguh.'
          : 'Gagal membuka penangguhan.',
      galat: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final opdId = widget.laporan.opdId;
    if (opdId == null) {
      return const _Catatan(
        'Aduan ini belum didisposisikan Dinas Kominfo ke OPD mana pun.',
      );
    }

    final pegawai = ref.watch(pegawaiOpdProvider(opdId)).valueOrNull ?? const [];
    final tim = ref.watch(timPetugasProvider(widget.laporan.id)).valueOrNull ??
        const <Map<String, dynamic>>[];

    if (!_terisiAwal && tim.isNotEmpty) {
      _terisiAwal = true;
      _pilihan.addAll(tim.map((t) => '${t['petugas_id']}'));
    }

    final sibuk = widget.sedangProses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Panel(
          judul: 'Penugasan pegawai',
          catatan: 'Satu aduan boleh dikerjakan beberapa pegawai. '
              'Pegawai pertama yang dipilih menjadi ketua tim.',
          anak: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (pegawai.isEmpty)
                const Text(
                  'Belum ada pegawai terdaftar pada OPD ini.',
                  style: TextStyle(fontSize: 12.5, color: AppTheme.teksLembut),
                )
              else if (pegawai.length <= 6)
                // Sedikit pegawai: chip langsung, tanpa dialog tambahan.
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in pegawai)
                      FilterChip(
                        label: Text(
                          p.isActive
                              ? p.namaLengkap
                              : '${p.namaLengkap} (nonaktif)',
                        ),
                        selected: _pilihan.contains(p.id),
                        selectedColor: AppTheme.primerMuda,
                        checkmarkColor: AppTheme.primer,
                        onSelected: sibuk
                            ? null
                            : (v) => setState(() {
                                  if (v) {
                                    _pilihan.add(p.id);
                                  } else {
                                    _pilihan.remove(p.id);
                                  }
                                }),
                      ),
                  ],
                )
              else
                // Banyak pegawai: dropdown dengan pencarian, bukan deretan
                // chip yang memanjang.
                _PemilihPegawai(
                  pegawai: pegawai,
                  terpilih: _pilihan,
                  enabled: !sibuk,
                  onUbah: (baru) => setState(() {
                    _pilihan
                      ..clear()
                      ..addAll(baru);
                  }),
                ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: sibuk || pegawai.isEmpty ? null : _tugaskan,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primer,
                  minimumSize: const Size.fromHeight(46),
                ),
                icon: const Icon(Icons.how_to_reg_outlined, size: 19),
                label: Text(
                  _pilihan.length > 1
                      ? 'Tugaskan ${_pilihan.length} pegawai'
                      : 'Tugaskan pegawai',
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: sibuk ? null : _diKantor,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primerTerang,
                  side: const BorderSide(color: AppTheme.primerTerang),
                  minimumSize: const Size.fromHeight(46),
                ),
                icon: const Icon(Icons.apartment_outlined, size: 18),
                label: const Text('Penyelesaian di kantor'),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pakai "Penyelesaian di kantor" untuk aduan yang tidak perlu '
                'dikerjakan di lapangan — admin OPD sendiri yang mengisi '
                'laporan penyelesaiannya.',
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.4,
                  color: AppTheme.teksLembut,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _TimRingkas(laporanId: widget.laporan.id),
        const SizedBox(height: 16),
        Panel(
          judul: 'Penangguhan',
          catatan: 'Alasan penangguhan ditampilkan kepada warga pada detail '
              'aduannya. Hitungan batas waktu berhenti selama ditangguhkan.',
          anak: widget.laporan.ditangguhkan
              ? FilledButton.icon(
                  onPressed: sibuk ? null : _buka,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.hijau,
                    minimumSize: const Size.fromHeight(46),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: const Text('Buka penangguhan'),
                )
              : OutlinedButton.icon(
                  onPressed: sibuk ? null : _tangguhkan,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.emasTua,
                    side: const BorderSide(color: AppTheme.emasTua),
                    minimumSize: const Size.fromHeight(46),
                  ),
                  icon: const Icon(Icons.pause_circle_outline, size: 19),
                  label: const Text('Tangguhkan aduan'),
                ),
        ),
      ],
    );
  }
}

Future<String?> _tanyaAlasan(BuildContext context) {
  final ctrl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Alasan penangguhan'),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        minLines: 3,
        maxLines: 5,
        decoration: const InputDecoration(
          hintText: 'Mis. menunggu material, menunggu anggaran, '
              'menunggu koordinasi dengan instansi lain',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            final t = ctrl.text.trim();
            if (t.length < 5) return;
            Navigator.of(ctx).pop(t);
          },
          child: const Text('Tangguhkan'),
        ),
      ],
    ),
  );
}

// ============================================================
// PEMILIH PEGAWAI DENGAN PENCARIAN (dipakai bila pegawai cukup banyak)
// ============================================================
class _PemilihPegawai extends StatelessWidget {
  const _PemilihPegawai({
    required this.pegawai,
    required this.terpilih,
    required this.enabled,
    required this.onUbah,
  });

  final List<Profil> pegawai;
  final Set<String> terpilih;
  final bool enabled;
  final void Function(Set<String>) onUbah;

  Future<void> _buka(BuildContext context) async {
    final hasil = await showDialog<Set<String>>(
      context: context,
      builder: (_) => _DialogCariPegawai(pegawai: pegawai, awal: terpilih),
    );
    if (hasil != null) onUbah(hasil);
  }

  @override
  Widget build(BuildContext context) {
    final nama = [
      for (final p in pegawai)
        if (terpilih.contains(p.id)) p.namaLengkap,
    ];

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: enabled ? () => _buka(context) : null,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Pilih pegawai (${pegawai.length} tersedia)',
          suffixIcon: const Icon(Icons.search),
        ),
        child: nama.isEmpty
            ? const Text(
                'Ketuk untuk mencari & memilih pegawai',
                style: TextStyle(color: AppTheme.teksLembut, fontSize: 13),
              )
            : Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final n in nama)
                    Chip(
                      label: Text(n, style: const TextStyle(fontSize: 12.5)),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: AppTheme.primerMuda,
                    ),
                ],
              ),
      ),
    );
  }
}

class _DialogCariPegawai extends StatefulWidget {
  const _DialogCariPegawai({required this.pegawai, required this.awal});

  final List<Profil> pegawai;
  final Set<String> awal;

  @override
  State<_DialogCariPegawai> createState() => _DialogCariPegawaiState();
}

class _DialogCariPegawaiState extends State<_DialogCariPegawai> {
  late final Set<String> _pilihan = {...widget.awal};
  String _cari = '';

  @override
  Widget build(BuildContext context) {
    final kata = _cari.trim().toLowerCase();
    final hasil = kata.isEmpty
        ? widget.pegawai
        : widget.pegawai
            .where((p) => p.namaLengkap.toLowerCase().contains(kata))
            .toList();

    return AlertDialog(
      title: const Text('Pilih pegawai'),
      content: SizedBox(
        width: 380,
        height: 420,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Cari nama pegawai…',
                prefixIcon: Icon(Icons.search, size: 20),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _cari = v),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: hasil.isEmpty
                  ? const Center(
                      child: Text(
                        'Tidak ditemukan.',
                        style: TextStyle(color: AppTheme.teksLembut),
                      ),
                    )
                  : ListView.builder(
                      itemCount: hasil.length,
                      itemBuilder: (context, i) {
                        final p = hasil[i];
                        return CheckboxListTile(
                          dense: true,
                          title: Text(
                            p.isActive
                                ? p.namaLengkap
                                : '${p.namaLengkap} (nonaktif)',
                          ),
                          subtitle: p.jabatan == null ? null : Text(p.jabatan!),
                          value: _pilihan.contains(p.id),
                          onChanged: (v) => setState(() {
                            if (v ?? false) {
                              _pilihan.add(p.id);
                            } else {
                              _pilihan.remove(p.id);
                            }
                          }),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_pilihan),
          child: Text(
            _pilihan.isEmpty ? 'Selesai' : 'Pilih ${_pilihan.length} pegawai',
          ),
        ),
      ],
    );
  }
}

// ============================================================
// DAFTAR TIM YANG DITUGASKAN
// ============================================================
class _TimRingkas extends ConsumerWidget {
  const _TimRingkas({required this.laporanId});
  final String laporanId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tim = ref.watch(timPetugasProvider(laporanId)).valueOrNull ??
        const <Map<String, dynamic>>[];
    if (tim.isEmpty) return const SizedBox.shrink();

    return Panel(
      judul: 'Tim yang ditugaskan',
      catatan: '${tim.length} pegawai',
      anak: Column(
        children: [
          for (final t in tim)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(
                    t['peran'] == 'ketua'
                        ? Icons.star_rounded
                        : Icons.person_outline,
                    size: 18,
                    color: t['peran'] == 'ketua'
                        ? AppTheme.emas
                        : AppTheme.teksLembut,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      t['petugas'] is Map
                          ? '${(t['petugas'] as Map)['nama_lengkap']}'
                          : 'Pegawai',
                      style: const TextStyle(fontSize: 13.5),
                    ),
                  ),
                  Text(
                    t['diterima_at'] == null ? 'belum diterima' : 'diterima',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: t['diterima_at'] == null
                          ? AppTheme.peringatan
                          : AppTheme.hijau,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// POTONGAN KECIL
// ============================================================
void pesanMonitor(BuildContext context, String teks, {bool galat = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(teks),
      backgroundColor: galat ? AppTheme.merah : AppTheme.hijau,
    ),
  );
}

class _BarisInfo extends StatelessWidget {
  const _BarisInfo({
    required this.ikon,
    required this.judul,
    required this.isi,
    this.warna = AppTheme.primer,
  });

  final IconData ikon;
  final String judul;
  final String isi;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: warna.withAlpha(24),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(ikon, size: 17, color: warna),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.teks,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isi,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.teksLembut,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Catatan extends StatelessWidget {
  const _Catatan(this.teks);
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.primerMuda,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppTheme.primer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              teks,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: AppTheme.primerTua,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
