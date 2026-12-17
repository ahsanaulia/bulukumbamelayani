// lib/features/notifikasi/presentation/providers/notifikasi_providers.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/supabase_service.dart';
import '../../data/notifikasi_model.dart';

/// Aliran realtime notifikasi milik pengguna yang sedang login.
/// RLS sudah membatasi baris ke `profile_id = auth.uid()`, filter `.eq()`
/// di sini hanya mempercepat.
final notifikasiProvider = StreamProvider<List<Notifikasi>>((ref) {
  final client = ref.watch(supabaseProvider);
  ref.watch(authStateProvider);
  final uid = client.auth.currentUser?.id;
  if (uid == null) return Stream.value(const <Notifikasi>[]);

  return client
      .from('notifikasi')
      .stream(primaryKey: ['id'])
      .eq('profile_id', uid)
      .order('created_at', ascending: false)
      .limit(50)
      .map((rows) => rows.map(Notifikasi.fromMap).toList());
});

final jumlahNotifikasiBaruProvider = Provider<int>((ref) {
  final daftar = ref.watch(notifikasiProvider).valueOrNull ?? const [];
  return daftar.where((n) => !n.isRead).length;
});

/// Tandai satu notifikasi terbaca.
final tandaiNotifikasiProvider =
    Provider<Future<void> Function(String id)>((ref) {
  return (id) async {
    await ref.read(supabaseProvider).from('notifikasi').update({
      'is_read': true,
      'read_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  };
});

/// Tandai semua notifikasi terbaca.
final tandaiSemuaNotifikasiProvider =
    Provider<Future<void> Function()>((ref) {
  return () async {
    final client = ref.read(supabaseProvider);
    final uid = client.auth.currentUser?.id;
    if (uid == null) return;
    await client
        .from('notifikasi')
        .update({
          'is_read': true,
          'read_at': DateTime.now().toIso8601String(),
        })
        .eq('profile_id', uid)
        .eq('is_read', false);
  };
});
