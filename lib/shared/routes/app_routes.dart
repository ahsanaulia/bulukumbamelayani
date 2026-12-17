// lib/shared/routes/app_routes.dart

class AppRoutes {
  const AppRoutes._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String lengkapiProfil = '/lengkapi-profil';
  static const String lengkapiDataWarga = '/lengkapi-data-warga';
  static const String akunNonaktif = '/akun-nonaktif';

  /// Root tiap shell aplikasi.
  static const String masyarakat = '/masyarakat';
  static const String pegawai = '/pegawai';
  static const String opd = '/opd';
  static const String kominfo = '/kominfo';

  static const List<String> areaRole = [masyarakat, pegawai, opd, kominfo];

  static const List<String> publik = [
    splash,
    login,
    register,
    akunNonaktif,
  ];
}
