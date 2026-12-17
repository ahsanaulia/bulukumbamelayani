// lib/features/chat/presentation/pages/daftar_chat_saya_page.dart
//
// Daftar chat milik warga (atau pegawai), dikelompokkan berdasarkan tiket
// aduan — bukan cuma satu utas ke Admin Kominfo. Dibuka dari item navbar
// "Hubungi Admin". Utas opd_warga/petugas_warga otomatis hilang dari daftar
// ini begitu tiketnya berstatus selesai (baris percakapan-nya dihapus di
// basis data).

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../data/chat_models.dart';
import '../providers/chat_providers.dart';
import 'chat_page.dart';

Future<void> bukaDaftarChatSaya(BuildContext context) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const DaftarChatSayaPage()),
    );

class DaftarChatSayaPage extends ConsumerWidget {
  const DaftarChatSayaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(daftarUtasSayaProvider);

    return Scaffold(
      backgroundColor: AppTheme.latar,
      appBar: AppBar(title: const Text('Hubungi Admin')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              pesanChatError(e),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.merah),
            ),
          ),
        ),
        data: (daftar) {
          Percakapan? kominfo;
          final tiket = <Percakapan>[];
          for (final p in daftar) {
            if (p.jenis == 'warga_kominfo') {
              kominfo = p;
            } else if (p.terkaitTiket) {
              tiket.add(p);
            }
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
            children: [
              const _JudulBagian('Admin Kominfo'),
              const SizedBox(height: 8),
              _BarisKominfo(utas: kominfo),
              const SizedBox(height: 22),
              const _JudulBagian('Percakapan per Aduan'),
              const SizedBox(height: 4),
              const Text(
                'Muncul bila OPD atau petugas menghubungi Anda terkait aduan '
                'tertentu. Otomatis hilang setelah aduan itu selesai.',
                style: TextStyle(fontSize: 11.5, color: AppTheme.teksLembut),
              ),
              const SizedBox(height: 10),
              if (tiket.isEmpty)
                const _KosongTiket()
              else
                for (final p in tiket)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: _BarisTiket(utas: p),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _JudulBagian extends StatelessWidget {
  const _JudulBagian(this.teks);
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Text(
      teks.toUpperCase(),
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.6,
        color: AppTheme.primer,
      ),
    );
  }
}

class _BarisKominfo extends StatelessWidget {
  const _BarisKominfo({required this.utas});
  final Percakapan? utas;

  @override
  Widget build(BuildContext context) {
    final belumDibaca = utas?.belumDibacaLawan ?? 0;
    return _KartuUtas(
      ikon: Icons.account_balance_outlined,
      warnaIkon: AppTheme.primer,
      warnaLatarIkon: AppTheme.primerMuda,
      judul: 'Dinas Komunikasi dan Informatika',
      subjudul: utas?.pesanTerakhir ?? 'Tanyakan apa pun di luar urusan aduan',
      waktu: utas?.pesanTerakhirAt,
      belumDibaca: belumDibaca,
      onTap: () => utas == null
          ? bukaChatSaya(context)
          : bukaChatUtas(
              context,
              utas!.id,
              judul: 'Hubungi Admin',
              keterangan: 'Dinas Komunikasi dan Informatika',
            ),
    );
  }
}

class _BarisTiket extends StatelessWidget {
  const _BarisTiket({required this.utas});
  final Percakapan utas;

  @override
  Widget build(BuildContext context) {
    final judulTiket = utas.laporanJudul ?? 'Aduan Anda';
    final nomor = utas.laporanNomorTiket;
    return _KartuUtas(
      ikon: utas.jenis == 'petugas_warga'
          ? Icons.engineering_outlined
          : Icons.apartment_outlined,
      warnaIkon: AppTheme.emasTua,
      warnaLatarIkon: AppTheme.emasMuda,
      judul: judulTiket,
      kicker: nomor,
      subjudul: utas.pesanTerakhir ??
          'Pesan dari ${utas.namaLawan ?? (utas.jenis == 'petugas_warga' ? 'Petugas' : 'OPD')}',
      waktu: utas.pesanTerakhirAt,
      belumDibaca: utas.belumDibacaLawan,
      onTap: () => bukaChatUtas(
        context,
        utas.id,
        judul: judulTiket,
        keterangan: utas.namaLawan,
      ),
    );
  }
}

class _KosongTiket extends StatelessWidget {
  const _KosongTiket();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.garis),
      ),
      child: const Text(
        'Belum ada percakapan terkait aduan.',
        style: TextStyle(fontSize: 12.5, color: AppTheme.teksLembut),
      ),
    );
  }
}

class _KartuUtas extends StatelessWidget {
  const _KartuUtas({
    required this.ikon,
    required this.warnaIkon,
    required this.warnaLatarIkon,
    required this.judul,
    required this.subjudul,
    required this.waktu,
    required this.belumDibaca,
    required this.onTap,
    this.kicker,
  });

  final IconData ikon;
  final Color warnaIkon;
  final Color warnaLatarIkon;
  final String judul;
  final String? kicker;
  final String subjudul;
  final DateTime? waktu;
  final int belumDibaca;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tebal = belumDibaca > 0;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: tebal ? AppTheme.primer.withAlpha(90) : AppTheme.garis,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: warnaLatarIkon,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(ikon, color: warnaIkon, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (kicker != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          kicker!,
                          style: const TextStyle(
                            fontSize: 10,
                            letterSpacing: 0.3,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.teksLembut,
                          ),
                        ),
                      ),
                    Text(
                      judul,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: tebal ? FontWeight.w800 : FontWeight.w600,
                        color: AppTheme.teks,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subjudul,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.teksLembut,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (waktu != null)
                    Text(
                      waktuLalu(waktu!),
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppTheme.teksLembut,
                      ),
                    ),
                  if (belumDibaca > 0) ...[
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: const BoxDecoration(
                        color: AppTheme.emas,
                        borderRadius: BorderRadius.all(Radius.circular(20)),
                      ),
                      child: Text(
                        '$belumDibaca',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
