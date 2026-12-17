// lib/features/chat/presentation/pages/chat_page.dart
//
// Satu layar percakapan, dipakai tiga pihak:
//   warga      → "Hubungi" (utas ke Dinas Kominfo)
//   admin OPD  → "Chat Infokom"
//   Kominfo    → membuka salah satu utas dari daftar

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../core/network/supabase_service.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../data/chat_models.dart';
import '../providers/chat_providers.dart';

/// Membuka layar percakapan milik pengguna sendiri (warga / admin OPD / pegawai).
Future<void> bukaChatSaya(
  BuildContext context, {
  String? judul,
  String? keterangan,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChatPage(judul: judul, keterangan: keterangan),
    ),
  );
}

/// Membuka satu utas tertentu (dipakai dasbor Kominfo).
Future<void> bukaChatUtas(
  BuildContext context,
  String percakapanId, {
  String? judul,
  String? keterangan,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChatPage(
        percakapanId: percakapanId,
        judul: judul,
        keterangan: keterangan,
      ),
    ),
  );
}

class ChatPage extends ConsumerStatefulWidget {
  const ChatPage({
    super.key,
    this.percakapanId,
    this.judul,
    this.keterangan,
  });

  /// Bila kosong, utas milik pengguna sendiri yang dibuka.
  final String? percakapanId;
  final String? judul;
  final String? keterangan;

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  String? _idTerbaca;

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _keBawah() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  Future<void> _kirim(String percakapanId) async {
    final teks = _ctrl.text.trim();
    if (teks.isEmpty) return;
    _ctrl.clear();
    final ok = await ref.read(aksiChatProvider.notifier).kirim(percakapanId, teks);
    if (!mounted) return;
    if (!ok) {
      final e = ref.read(aksiChatProvider).error;
      _ctrl.text = teks;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.merah,
          content: Text(e == null ? 'Pesan gagal dikirim.' : pesanChatError(e)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.percakapanId != null) {
      return _bangun(widget.percakapanId!);
    }
    final async = ref.watch(utasSayaProvider);
    return async.when(
      loading: () => const _Kerangka(child: Center(child: CircularProgressIndicator())),
      error: (e, _) => _Kerangka(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              pesanChatError(e),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.merah),
            ),
          ),
        ),
      ),
      data: _bangun,
    );
  }

  Widget _bangun(String percakapanId) {
    final pesanAsync = ref.watch(pesanProvider(percakapanId));

    if (_idTerbaca != percakapanId) {
      _idTerbaca = percakapanId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(aksiChatProvider.notifier).tandaiDibaca(percakapanId);
      });
    }

    return Scaffold(
      backgroundColor: AppTheme.latar,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.judul ?? 'Hubungi Admin',
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
            ),
            Text(
              widget.keterangan ?? 'Dinas Komunikasi dan Informatika',
              style: const TextStyle(fontSize: 11.5, color: Color(0xCCFFFFFF)),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: pesanAsync.when(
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
              data: (list) {
                _keBawah();
                if (list.isEmpty) return const _ChatKosong();
                return ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final p = list[i];
                    final sebelum = i == 0 ? null : list[i - 1];
                    final hariBaru = sebelum == null ||
                        !_hariSama(sebelum.createdAt, p.createdAt);
                    return Column(
                      children: [
                        if (hariBaru) _PemisahHari(tanggal: p.createdAt),
                        _Gelembung(pesan: p),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          _KotakKirim(
            ctrl: _ctrl,
            sedang: ref.watch(aksiChatProvider).isLoading,
            onKirim: () => _kirim(percakapanId),
          ),
        ],
      ),
    );
  }

  static bool _hariSama(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _Kerangka extends StatelessWidget {
  const _Kerangka({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTheme.latar,
        appBar: AppBar(title: const Text('Hubungi Admin')),
        body: child,
      );
}

// ============================================================
// GELEMBUNG
// ============================================================
class _Gelembung extends ConsumerWidget {
  const _Gelembung({required this.pesan});
  final Pesan pesan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Gelembung milik sendiri = pesan yang dikirim oleh akun yang sedang masuk.
    final uidSaya = ref.watch(currentUserProvider)?.id;
    final milikSaya = uidSaya != null && uidSaya == pesan.pengirimId;

    final warna = milikSaya
        ? AppTheme.primer
        : (pesan.sisi == 'kominfo' ? AppTheme.primerMuda : AppTheme.emasMuda);
    final warnaTeks = milikSaya ? Colors.white : AppTheme.teks;

    return Align(
      alignment: milikSaya ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 9),
        decoration: BoxDecoration(
          color: warna,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(milikSaya ? 18 : 5),
            bottomRight: Radius.circular(milikSaya ? 5 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!milikSaya)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  _labelSisi(pesan.sisi),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: AppTheme.primer,
                  ),
                ),
              ),
            Text(
              pesan.isi,
              style: TextStyle(fontSize: 14, height: 1.45, color: warnaTeks),
            ),
            const SizedBox(height: 3),
            Text(
              _jam(pesan.createdAt),
              style: TextStyle(
                fontSize: 10,
                color: milikSaya ? const Color(0xAAFFFFFF) : AppTheme.teksLembut,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _labelSisi(String sisi) => switch (sisi) {
        'kominfo' => 'DINAS KOMINFO',
        'opd' => 'ADMIN OPD',
        _ => 'WARGA',
      };

  static String _jam(DateTime t) {
    final l = t.toLocal();
    return '${l.hour.toString().padLeft(2, '0')}:'
        '${l.minute.toString().padLeft(2, '0')}';
  }
}

class _PemisahHari extends StatelessWidget {
  const _PemisahHari({required this.tanggal});
  final DateTime tanggal;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.garis),
          ),
          child: Text(
            tanggalIndo(tanggal),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.teksLembut,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatKosong extends StatelessWidget {
  const _ChatKosong();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 74,
              height: 74,
              decoration: const BoxDecoration(
                color: AppTheme.primerMuda,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.chat_bubble_outline,
                  size: 34, color: AppTheme.primer),
            ),
            const SizedBox(height: 16),
            const Text(
              'Belum ada percakapan',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.teks,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Tulis pesan Anda di bawah. Admin akan membalas pada jam kerja.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: AppTheme.teksLembut,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// KOTAK KIRIM
// ============================================================
class _KotakKirim extends StatelessWidget {
  const _KotakKirim({
    required this.ctrl,
    required this.sedang,
    required this.onKirim,
  });

  final TextEditingController ctrl;
  final bool sedang;
  final VoidCallback onKirim;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 11),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppTheme.garis)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: ctrl,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => onKirim(),
                decoration: InputDecoration(
                  hintText: 'Tulis pesan…',
                  isDense: true,
                  filled: true,
                  fillColor: const Color(0xFFF4F7FB),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 9),
            Material(
              color: AppTheme.primer,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: sedang ? null : onKirim,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: sedang
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded,
                          size: 20, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
