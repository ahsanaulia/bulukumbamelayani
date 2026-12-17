// lib/features/chat/presentation/providers/chat_providers.dart

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/supabase_service.dart';
import '../../data/chat_models.dart';
import '../../data/chat_repository.dart';

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepository(ref.watch(supabaseProvider)),
);

// ============================================================
// DENYUT REALTIME — pemicu penyegaran daftar & lencana
// ============================================================
final denyutPercakapanProvider =
    StreamProvider<List<Map<String, dynamic>>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(chatRepositoryProvider).denyutPercakapan();
});

/// Utas milik pengguna yang sedang masuk (warga / admin OPD).
final utasSayaProvider = FutureProvider<String>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(chatRepositoryProvider).utasSaya();
});

/// Jumlah pesan belum dibaca untuk warga atau admin OPD.
final belumDibacaSayaProvider = Provider<int>((ref) {
  final rows = ref.watch(denyutPercakapanProvider).valueOrNull ?? const [];
  var n = 0;
  for (final r in rows) {
    n += (r['belum_dibaca_lawan'] as num?)?.toInt() ?? 0;
  }
  return n;
});

/// Jumlah pesan belum dibaca untuk admin utama Kominfo.
final belumDibacaKominfoProvider = Provider<int>((ref) {
  final rows = ref.watch(denyutPercakapanProvider).valueOrNull ?? const [];
  var n = 0;
  for (final r in rows) {
    n += (r['belum_dibaca_kominfo'] as num?)?.toInt() ?? 0;
  }
  return n;
});

/// Daftar utas untuk dasbor Kominfo, disaring per jenis.
final daftarUtasProvider =
    FutureProvider.family<List<Percakapan>, String>((ref, jenis) async {
  ref.watch(denyutPercakapanProvider);
  return ref.watch(chatRepositoryProvider).daftarUtas(jenis: jenis);
});

/// Seluruh utas milik warga/pegawai yang sedang masuk — utas Kominfo
/// maupun utas per-tiket (opd_warga, petugas_warga), RLS yang menyaring.
/// Dipakai daftar chat warga, dikelompokkan per aduan.
final daftarUtasSayaProvider = FutureProvider<List<Percakapan>>((ref) async {
  ref.watch(denyutPercakapanProvider);
  return ref.watch(chatRepositoryProvider).daftarUtas();
});

final utasProvider =
    FutureProvider.family<Percakapan?, String>((ref, id) async {
  ref.watch(denyutPercakapanProvider);
  return ref.watch(chatRepositoryProvider).utas(id);
});

// ============================================================
// ISI PERCAKAPAN — REALTIME
// ============================================================
final pesanProvider =
    StreamProvider.family<List<Pesan>, String>((ref, percakapanId) {
  ref.watch(authStateProvider);
  return ref.watch(chatRepositoryProvider).streamPesan(percakapanId);
});

// ============================================================
// AKSI
// ============================================================
final aksiChatProvider =
    AsyncNotifierProvider.autoDispose<AksiChat, void>(AksiChat.new);

class AksiChat extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  ChatRepository get _repo => ref.read(chatRepositoryProvider);

  Future<bool> kirim(String percakapanId, String isi) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repo.kirim(percakapanId, isi));
    return !state.hasError;
  }

  Future<void> tandaiDibaca(String percakapanId) async {
    try {
      await _repo.tandaiDibaca(percakapanId);
    } catch (_) {
      // penanda baca tidak boleh menjatuhkan tampilan
    }
  }

  Future<String?> bukaUtasOpd(String opdId) async {
    try {
      return await _repo.utasOpd(opdId);
    } catch (_) {
      return null;
    }
  }
}

String pesanChatError(Object error) {
  if (error is ChatGagal) return error.pesan;
  final teks = error.toString();
  if (teks.contains('row-level security') ||
      teks.contains('tidak memiliki akses')) {
    return 'Anda tidak memiliki akses ke percakapan ini.';
  }
  if (teks.contains('SocketException') || teks.contains('Failed host lookup')) {
    return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
  }
  return teks.startsWith('Exception: ') ? teks.substring(11) : teks;
}
