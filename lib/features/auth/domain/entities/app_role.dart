// lib/features/auth/domain/entities/app_role.dart

/// Role menentukan shell aplikasi yang dibuka setelah login.
enum AppRole {
  masyarakat('masyarakat', 'Masyarakat'),
  pegawaiOpd('pegawai_opd', 'Pegawai OPD'),
  adminOpd('admin_opd', 'Admin OPD'),
  adminUtama('admin_utama', 'Admin Utama (KOMINFO)'),
  bupati('bupati', 'Bupati');

  const AppRole(this.db, this.label);

  /// Nilai enum `app_role` di PostgreSQL.
  final String db;
  final String label;

  static AppRole fromDb(String? value) {
    for (final r in AppRole.values) {
      if (r.db == value) return r;
    }
    return AppRole.masyarakat;
  }

  /// Halaman awal setiap role.
  String get homePath {
    switch (this) {
      case AppRole.masyarakat:
        return '/masyarakat';
      case AppRole.pegawaiOpd:
        return '/pegawai';
      case AppRole.adminOpd:
        return '/opd';
      case AppRole.adminUtama:
      case AppRole.bupati:
        return '/kominfo';
    }
  }

  bool get pakaiDashboard =>
      this == AppRole.adminOpd ||
      this == AppRole.adminUtama ||
      this == AppRole.bupati;

  /// Bupati melihat seluruh kabupaten tetapi tidak boleh mengubah data.
  bool get hanyaBaca => this == AppRole.bupati;

  /// Akses lintas OPD (seluruh kabupaten).
  bool get lintasOpd =>
      this == AppRole.adminUtama || this == AppRole.bupati;

  /// Terikat pada satu OPD.
  bool get terikatOpd =>
      this == AppRole.pegawaiOpd || this == AppRole.adminOpd;
}
