// lib/core/utils/ikon_laporan.dart

import 'package:material_ui/material_ui.dart';

/// Ikon cadangan bila `jenis_laporan.icon_url` belum diisi admin.
IconData ikonJenisLaporan(String nama) {
  final n = nama.toLowerCase();
  if (n.contains('jalan') || n.contains('jembatan')) return Icons.add_road;
  if (n.contains('drainase') || n.contains('banjir')) return Icons.water;
  if (n.contains('penerangan') || n.contains('lampu')) {
    return Icons.lightbulb_outline;
  }
  if (n.contains('sampah') || n.contains('kebersihan')) {
    return Icons.delete_outline;
  }
  if (n.contains('pencemaran') || n.contains('lingkungan')) return Icons.park;
  if (n.contains('air')) return Icons.water_drop_outlined;
  if (n.contains('rumah sakit')) return Icons.local_hospital_outlined;
  if (n.contains('kesehatan')) return Icons.health_and_safety_outlined;
  if (n.contains('pendidikan') || n.contains('sekolah')) return Icons.school;
  if (n.contains('sosial') || n.contains('bantuan')) {
    return Icons.volunteer_activism;
  }
  if (n.contains('kependudukan') || n.contains('administrasi')) {
    return Icons.badge_outlined;
  }
  if (n.contains('ketertiban')) return Icons.local_police_outlined;
  if (n.contains('kebakaran')) return Icons.local_fire_department_outlined;
  if (n.contains('bencana')) return Icons.warning_amber_outlined;
  if (n.contains('perhubungan') || n.contains('lalu lintas')) {
    return Icons.traffic_outlined;
  }
  if (n.contains('pertanian') || n.contains('irigasi')) return Icons.agriculture;
  if (n.contains('perikanan') || n.contains('nelayan')) return Icons.set_meal;
  if (n.contains('pariwisata')) return Icons.beach_access_outlined;
  if (n.contains('perizinan') || n.contains('investasi')) {
    return Icons.assignment_turned_in_outlined;
  }
  if (n.contains('perumahan') || n.contains('permukiman')) {
    return Icons.home_work_outlined;
  }
  if (n.contains('desa') || n.contains('kelurahan')) {
    return Icons.holiday_village_outlined;
  }
  if (n.contains('aparatur') || n.contains('pelayanan')) {
    return Icons.support_agent;
  }
  return Icons.report_gmailerrorred_outlined;
}

/// Ikon kategori aduan. `kunci` berasal dari kolom `kategori_laporan.ikon`,
/// `nama` dipakai sebagai cadangan bila kuncinya belum diisi admin.
IconData ikonKategori(String? kunci, String nama) {
  switch (kunci) {
    case 'jalan':
      return Icons.add_road;
    case 'air':
      return Icons.water_drop_outlined;
    case 'listrik':
      return Icons.lightbulb_outline;
    case 'sampah':
      return Icons.delete_outline;
    case 'kesehatan':
      return Icons.health_and_safety_outlined;
    case 'pendidikan':
      return Icons.school_outlined;
    case 'keamanan':
      return Icons.local_police_outlined;
    case 'bencana':
      return Icons.warning_amber_rounded;
    case 'layanan':
      return Icons.support_agent;
    case 'lainnya':
      return Icons.more_horiz;
  }
  return ikonJenisLaporan(nama);
}
