// lib/core/services/bunyi_service.dart

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bunyi + getar saat ada notifikasi masuk (tugas baru, ucapan Bupati,
/// pengumuman, perubahan status aduan).
///
/// Catatan: ini adalah bunyi DI DALAM aplikasi. Agar HP tetap berbunyi
/// ketika aplikasi ditutup, tahap berikutnya adalah FCM + notifikasi sistem.
class BunyiNotifikasi {
  const BunyiNotifikasi._();

  static final AudioPlayer _pemutar = AudioPlayer(playerId: 'lapor-notif')
    ..setReleaseMode(ReleaseMode.stop);

  static DateTime _terakhir = DateTime.fromMillisecondsSinceEpoch(0);

  /// Bunyikan sekali. Panggilan beruntun dalam 1,2 detik diabaikan supaya
  /// masuknya sepuluh notifikasi sekaligus tidak terdengar seperti alarm.
  static Future<void> mainkan({bool getar = true}) async {
    final kini = DateTime.now();
    if (kini.difference(_terakhir).inMilliseconds < 1200) return;
    _terakhir = kini;

    try {
      await _pemutar.stop();
      await _pemutar.play(
        AssetSource('sounds/notifikasi.wav'),
        volume: 1,
      );
    } catch (e) {
      // Web memblokir audio sebelum ada interaksi pengguna; jangan sampai
      // kegagalan bunyi menjatuhkan alur utama.
      debugPrint('Bunyi notifikasi gagal: $e');
    }

    if (getar) {
      try {
        await HapticFeedback.heavyImpact();
      } catch (_) {}
    }
  }
}
