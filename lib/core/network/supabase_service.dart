// lib/core/network/supabase_service.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/app_constants.dart';

// ============================================================
// PROVIDER DASAR SUPABASE
// ============================================================
final supabaseProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

/// Stream perubahan sesi login (dipakai router untuk memilih shell aplikasi).
final authStateProvider = StreamProvider<AuthState>(
  (ref) => ref.watch(supabaseProvider).auth.onAuthStateChange,
);

final currentUserProvider = Provider<User?>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(supabaseProvider).auth.currentUser;
});

final currentSessionProvider = Provider<Session?>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(supabaseProvider).auth.currentSession;
});

// ============================================================
// CEK KONEKSI
// ============================================================
class HasilKoneksi {
  final bool terhubung;
  final String pesan;
  final Duration durasi;

  const HasilKoneksi({
    required this.terhubung,
    required this.pesan,
    required this.durasi,
  });

  @override
  String toString() =>
      '${terhubung ? "OK" : "GAGAL"} (${durasi.inMilliseconds} ms) — $pesan';
}

class SupabaseService {
  const SupabaseService._();

  /// Uji koneksi ke project Supabase dengan membaca tabel master `daerah`.
  /// Tabel ini dapat dibaca semua user yang login; saat anonim, kegagalan
  /// karena RLS tetap membuktikan URL + anon key sudah benar.
  static Future<HasilKoneksi> cekKoneksi() async {
    final mulai = DateTime.now();
    try {
      final data = await Supabase.instance.client
          .from('daerah')
          .select('nama_kabupaten, nama_aplikasi')
          .limit(1)
          .maybeSingle()
          .timeout(const Duration(seconds: AppConstants.timeoutDuration));

      return HasilKoneksi(
        terhubung: true,
        pesan: data == null
            ? 'Terhubung, tabel daerah masih kosong'
            : 'Terhubung ke ${data['nama_kabupaten']}',
        durasi: DateTime.now().difference(mulai),
      );
    } on PostgrestException catch (e) {
      // 42P01 = tabel belum ada → migrasi belum dijalankan
      final belumMigrasi = e.code == '42P01';
      return HasilKoneksi(
        terhubung: !belumMigrasi,
        pesan: belumMigrasi
            ? 'Project terjangkau, tetapi migrasi SQL belum dijalankan'
            : 'Postgrest ${e.code}: ${e.message}',
        durasi: DateTime.now().difference(mulai),
      );
    } catch (e) {
      return HasilKoneksi(
        terhubung: false,
        pesan: '$e',
        durasi: DateTime.now().difference(mulai),
      );
    }
  }
}
