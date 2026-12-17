// lib/features/master/presentation/providers/master_providers.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/supabase_service.dart';
import '../../data/master_models.dart';

/// Identitas kabupaten (logo, nama aplikasi, nama bupati).
/// Dibaca juga sebelum login untuk branding splash & login screen.
final daerahProvider = FutureProvider<Daerah?>((ref) async {
  final row = await ref
      .watch(supabaseProvider)
      .from('daerah')
      .select()
      .eq('is_active', true)
      .limit(1)
      .maybeSingle();
  return row == null ? null : Daerah.fromMap(row);
});

final kecamatanListProvider = FutureProvider<List<Kecamatan>>((ref) async {
  final rows = await ref
      .watch(supabaseProvider)
      .from('kecamatan')
      .select('id, nama')
      .eq('is_active', true)
      .order('nama');
  return rows.map<Kecamatan>((e) => Kecamatan.fromMap(e)).toList();
});

/// Desa/kelurahan pada satu kecamatan.
final desaListProvider =
    FutureProvider.family<List<Desa>, String>((ref, kecamatanId) async {
  final rows = await ref
      .watch(supabaseProvider)
      .from('desa')
      .select('id, kecamatan_id, nama, jenis')
      .eq('kecamatan_id', kecamatanId)
      .eq('is_active', true)
      .order('nama');
  return rows.map<Desa>((e) => Desa.fromMap(e)).toList();
});

final pekerjaanListProvider = FutureProvider<List<Pekerjaan>>((ref) async {
  final rows = await ref
      .watch(supabaseProvider)
      .from('pekerjaan')
      .select('id, nama')
      .eq('is_active', true)
      .order('urutan');
  return rows.map<Pekerjaan>((e) => Pekerjaan.fromMap(e)).toList();
});

final opdListProvider = FutureProvider<List<Opd>>((ref) async {
  final rows = await ref
      .watch(supabaseProvider)
      .from('opd')
      .select('id, kode, nama, singkatan, logo_url, is_kominfo, bisa_ditag, latitude, longitude, alamat')
      .eq('is_active', true)
      .order('urutan');
  return rows.map<Opd>((e) => Opd.fromMap(e)).toList();
});

/// Kategori aduan aktif — sumber menu di beranda masyarakat dan form aduan.
final kategoriListProvider = FutureProvider<List<KategoriLaporan>>((ref) async {
  final rows = await ref
      .watch(supabaseProvider)
      .from('kategori_laporan')
      .select(
        'id, kode, nama, deskripsi, ikon, warna, contoh, '
        'sla_darurat_jam, sla_penting_jam, sla_umum_jam',
      )
      .eq('is_active', true)
      .order('urutan');
  return rows.map<KategoriLaporan>((e) => KategoriLaporan.fromMap(e)).toList();
});

/// ARSIP — jenis laporan lama. Tidak lagi tampil di aplikasi warga.
final jenisLaporanListProvider = FutureProvider<List<JenisLaporan>>((ref) async {
  final rows = await ref
      .watch(supabaseProvider)
      .from('jenis_laporan')
      .select(
        'id, nama, deskripsi, icon_url, warna, opd_id, '
        'sla_darurat_jam, sla_penting_jam, sla_umum_jam, '
        'opd:opd_id(nama, singkatan)',
      )
      .eq('is_active', true)
      .order('urutan');
  return rows.map<JenisLaporan>((e) => JenisLaporan.fromMap(e)).toList();
});
