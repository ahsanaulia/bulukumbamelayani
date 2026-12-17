// lib/features/masyarakat/presentation/providers/beranda_providers.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../master/data/master_models.dart';

/// Kategori aduan yang dipilih warga dari menu beranda,
/// dibaca oleh form buat aduan.
final kategoriTerpilihProvider =
    StateProvider<KategoriLaporan?>((ref) => null);
