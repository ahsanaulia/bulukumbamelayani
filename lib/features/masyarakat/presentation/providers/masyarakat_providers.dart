// lib/features/masyarakat/presentation/providers/masyarakat_providers.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

// Provider untuk menyimpan index tab yang dipilih
final selectedTabIndexProvider = StateProvider<int>((ref) => 0);

// Provider untuk data user (nanti diisi dari auth)
final userProvider = StateProvider<Map<String, dynamic>?>((ref) => null);