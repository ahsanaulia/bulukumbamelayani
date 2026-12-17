// lib/features/informasi/presentation/providers/informasi_providers.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/supabase_service.dart';
import '../../data/informasi_model.dart';

/// Denyut realtime tabel `informasi` yang sudah terbit.
final informasiStreamProvider =
    StreamProvider<List<Map<String, dynamic>>>((ref) {
  ref.watch(authStateProvider);
  return ref
      .watch(supabaseProvider)
      .from('informasi')
      .stream(primaryKey: ['id'])
      .eq('is_published', true)
      .order('published_at', ascending: false);
});

/// Informasi terbaru untuk kartu beranda (umum + pembangunan).
/// Denyut di atas dipakai sebagai pemicu; pengambilan penuh diperlukan
/// karena `stream()` tidak mendukung join ke tabel `opd`.
final informasiBerandaProvider = FutureProvider<List<Informasi>>((ref) async {
  final denyut = await ref.watch(informasiStreamProvider.future);
  if (denyut.isEmpty) return const <Informasi>[];

  final rows = await ref
      .watch(supabaseProvider)
      .from('informasi')
      .select(Informasi.kolomSelect)
      .eq('is_published', true)
      .order('is_pinned', ascending: false)
      .order('published_at', ascending: false)
      .limit(8);
  return rows.map<Informasi>((e) => Informasi.fromMap(e)).toList();
});

/// Daftar lengkap per jenis; `jenis` null = semua.
final informasiListProvider =
    FutureProvider.family<List<Informasi>, String?>((ref, jenis) async {
  await ref.watch(informasiStreamProvider.future);

  var query = ref
      .watch(supabaseProvider)
      .from('informasi')
      .select(Informasi.kolomSelect)
      .eq('is_published', true);

  if (jenis != null) {
    query = query.eq('jenis', jenis);
  }

  final rows = await query
      .order('is_pinned', ascending: false)
      .order('published_at', ascending: false)
      .limit(50);
  return rows.map<Informasi>((e) => Informasi.fromMap(e)).toList();
});
