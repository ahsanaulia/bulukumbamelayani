// lib/core/constants/app_constants.dart

class AppConstants {
  // ============================================================
  // SUPABASE CONFIGURATION
  // Override saat build:
  //   flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
  // ============================================================
  static const String supabaseProjectId = String.fromEnvironment(
    'SUPABASE_PROJECT_ID',
    defaultValue: 'aolvncdpmfzaadgtoqqi',
  );

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://aolvncdpmfzaadgtoqqi.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFvbHZuY2RwbWZ6YWFkZ3RvcXFpIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODc4NzA5OTksImV4cCI6MjEwMzQ0Njk5OX0.6FcmghnRlJuG2xIvByCl15EbRP194Sk_4SkHFAPVgHg',
  );

  // ============================================================
  // GOOGLE SIGN-IN
  // Client ID tipe "Web application" (bukan Android) — dipakai sebagai
  // serverClientId agar klaim `aud` token cocok dengan yang didaftarkan
  // di Supabase Auth > Providers > Google.
  // ============================================================
  static const String googleWebClientId =
      '591774065277-h642kpsoqpjl67uvh102a171htlfgs71.apps.googleusercontent.com';

  // ============================================================
  // APP CONFIGURATION
  // ============================================================
  static const String appName = 'Lapor Bulukumba';
  static const String appVersion = '1.0.0';

  /// Domain email sintetis untuk login masyarakat berbasis NIK.
  static const String domainWarga = 'warga.laporbulukumba.id';

  /// NIK (16 digit) -> email yang dipakai Supabase Auth.
  static String emailDariNik(String nik) => '${nik.trim()}@$domainWarga';

  // ============================================================
  // STORAGE BUCKET
  // ============================================================
  static const String bucketAvatar = 'avatars';
  static const String bucketLaporan = 'laporan';
  static const String bucketPenyelesaian = 'penyelesaian';
  static const String bucketInformasi = 'informasi';
  static const String bucketUcapan = 'ucapan';
  static const String bucketMaster = 'master';

  // ============================================================
  // API CONFIGURATION
  // ============================================================
  static const int timeoutDuration = 30; // detik
  static const int maxRetryAttempts = 3;
}
