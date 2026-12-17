// lib/features/ucapan/presentation/providers/ucapan_providers.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/supabase_service.dart';
import '../../data/ucapan_model.dart';

/// Denyut realtime: tiap baris `ucapan_penerima` milik pengguna ini.
/// Baris dibuat oleh `fanout_ucapan()` saat Bupati menekan "Kirim sekarang",
/// jadi begitu tersisip, aliran ini langsung berdenyut tanpa perlu refresh.
final ucapanPenerimaStreamProvider =
    StreamProvider<List<Map<String, dynamic>>>((ref) {
  final client = ref.watch(supabaseProvider);
  ref.watch(authStateProvider);
  final uid = client.auth.currentUser?.id;
  if (uid == null) return Stream.value(const <Map<String, dynamic>>[]);

  return client
      .from('ucapan_penerima')
      .stream(primaryKey: ['id'])
      .eq('profile_id', uid)
      .order('created_at', ascending: false);
});

/// Ucapan Bupati untuk pengguna yang sedang login, terbaru di atas.
/// `stream()` tidak bisa melakukan join, jadi denyut di atas dipakai sebagai
/// pemicu untuk mengambil ulang baris lengkapnya.
final ucapanSayaProvider = FutureProvider<List<UcapanSaya>>((ref) async {
  final penerima = await ref.watch(ucapanPenerimaStreamProvider.future);
  if (penerima.isEmpty) return const <UcapanSaya>[];

  final ids = penerima
      .take(30)
      .map((e) => e['id'] as String)
      .toList(growable: false);

  final rows = await ref
      .watch(supabaseProvider)
      .from('ucapan_penerima')
      .select(UcapanSaya.kolomSelect)
      .inFilter('id', ids)
      .order('created_at', ascending: false);

  return rows
      .map<UcapanSaya?>((e) => UcapanSaya.fromMap(e))
      .whereType<UcapanSaya>()
      .toList();
});

/// Ucapan terbaru untuk kartu "Pesan dari Bupati" di beranda.
final ucapanTerbaruProvider = Provider<UcapanSaya?>((ref) {
  final daftar = ref.watch(ucapanSayaProvider).valueOrNull;
  if (daftar == null || daftar.isEmpty) return null;
  return daftar.first;
});

final jumlahUcapanBelumDibacaProvider = Provider<int>((ref) {
  final daftar = ref.watch(ucapanSayaProvider).valueOrNull ?? const [];
  return daftar.where((u) => !u.isRead).length;
});

/// Tandai satu ucapan sebagai sudah dibaca.
final tandaiUcapanDibacaProvider =
    Provider<Future<void> Function(String penerimaId)>((ref) {
  return (penerimaId) async {
    await ref
        .read(supabaseProvider)
        .from('ucapan_penerima')
        .update({
          'is_read': true,
          'read_at': DateTime.now().toIso8601String(),
        })
        .eq('id', penerimaId);
    // Baris berubah → aliran realtime berdenyut sendiri; invalidate hanya
    // untuk memastikan tampilan langsung menyesuaikan.
    ref.invalidate(ucapanSayaProvider);
  };
});
