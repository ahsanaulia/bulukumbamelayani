// lib/shared/theme/app_theme.dart
//
// PALET WARNA
// Primer   : biru — warna dasar lambang Kabupaten Bulukumba (daerah maritim)
// Sekunder : kuning emas — bulir padi pada lambang (kemakmuran, aksen/CTA)
// Tersier  : hijau — kesuburan (status berhasil/selesai)
// Netral   : abu kebiruan untuk latar, garis, dan teks

import 'package:material_ui/material_ui.dart';

class AppTheme {
  const AppTheme._();

  // ---------------------------------------------------------------
  // PRIMER — biru maritim
  // ---------------------------------------------------------------
  static const Color primerTua = Color(0xFF06315C);
  static const Color primer = Color(0xFF0B4F8F);
  static const Color primerTerang = Color(0xFF1877C7);
  static const Color primerMuda = Color(0xFFE4EFFA);

  // ---------------------------------------------------------------
  // SEKUNDER — kuning emas padi
  // ---------------------------------------------------------------
  static const Color emas = Color(0xFFEFA80B);
  static const Color emasTua = Color(0xFFC98600);
  static const Color emasMuda = Color(0xFFFDF2D8);

  // ---------------------------------------------------------------
  // TERSIER — hijau kesuburan
  // ---------------------------------------------------------------
  static const Color hijau = Color(0xFF1E7A46);
  static const Color hijauTua = Color(0xFF12552F);
  static const Color hijauMuda = Color(0xFFE1F3E9);
  static const Color hijauLembut = Color(0xFFCBEBD7);

  // ---------------------------------------------------------------
  // STATUS
  // ---------------------------------------------------------------
  static const Color merah = Color(0xFFC62828);
  static const Color peringatan = Color(0xFFE07B10);
  static const Color info = Color(0xFF1877C7);
  static const Color ungu = Color(0xFF6A3FA0);
  static const Color unguTua = Color(0xFF472A73);
  static const Color unguMuda = Color(0xFFEDE6F6);
  static const Color unguLembut = Color(0xFFD9CBEF);

  // ---------------------------------------------------------------
  // NETRAL
  // ---------------------------------------------------------------
  static const Color latar = Color(0xFFF3F6FA);
  static const Color kartu = Colors.white;
  static const Color garis = Color(0xFFE2E8F0);
  static const Color teks = Color(0xFF15212E);
  static const Color teksLembut = Color(0xFF64748B);

  /// Bayangan lembut untuk kartu.
  static List<BoxShadow> get bayangan => const [
        BoxShadow(
          color: Color(0x14103A5E),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ];

  /// Aksen gradasi untuk blok "Pesan dari Bupati" & "Pengumuman" di beranda
  /// (versi lembut, latar kartu) — supaya kedua blok punya bingkai yang
  /// jelas, berbeda satu sama lain, dan tidak tabrakan dengan biru header
  /// atau oranye tombol aksi.
  static const LinearGradient gradasiHijau = LinearGradient(
    colors: [hijauMuda, hijauLembut],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient gradasiUngu = LinearGradient(
    colors: [unguMuda, unguLembut],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Versi tegas/jenuh dari kedua gradasi di atas — dipakai sebagai latar
  /// penuh satu layar (halaman detail pesan & pengumuman), bukan pastel.
  static const LinearGradient gradasiHijauTegas = LinearGradient(
    colors: [hijau, hijauTua],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient gradasiUnguTegas = LinearGradient(
    colors: [ungu, unguTua],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Biru tegas untuk hero halaman detail Pesan Bupati.
  static const LinearGradient gradasiBiruTegas = LinearGradient(
    colors: [primer, primerTua],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Ungu lebih tua/gelap dari [unguTua], untuk hero Pengumuman.
  static const Color unguGelap = Color(0xFF2A1944);

  static const LinearGradient gradasiUnguGelap = LinearGradient(
    colors: [unguTua, unguGelap],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Warna cadangan ikon menu bila `jenis_laporan.warna` belum diisi.
  static const List<Color> paletMenu = [
    primer,
    emas,
    hijau,
    ungu,
    Color(0xFF0E8C8C),
    Color(0xFFD1495B),
    Color(0xFF3F6FB5),
    Color(0xFF7A5C1E),
  ];

  static ThemeData get terang {
    final scheme = ColorScheme.fromSeed(
      seedColor: primer,
      primary: primer,
      secondary: emas,
      tertiary: hijau,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: latar,
      appBarTheme: const AppBarTheme(
        backgroundColor: primer,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primer,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primer,
          minimumSize: const Size(double.infinity, 50),
          side: const BorderSide(color: garis),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primer),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: garis),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: garis),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primer, width: 1.6),
        ),
        labelStyle: const TextStyle(color: teksLembut),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
      ),
      chipTheme: const ChipThemeData(
        side: BorderSide(color: garis),
        backgroundColor: Colors.white,
      ),
      dividerTheme: const DividerThemeData(
        space: 1,
        thickness: 1,
        color: garis,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: primerMuda,
        elevation: 3,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  /// Ubah string hex dari database ('#0B4F8F') menjadi Color.
  static Color dariHex(String? hex, [Color fallback = primer]) {
    if (hex == null || hex.trim().isEmpty) return fallback;
    var h = hex.replaceAll('#', '').trim();
    if (h.length == 6) h = 'FF$h';
    if (h.length != 8) return fallback;
    final nilai = int.tryParse(h, radix: 16);
    return nilai == null ? fallback : Color(nilai);
  }

  /// Warna badge prioritas laporan.
  ///
  /// Sejak migrasi 16 prioritas tidak lagi ditetapkan siapa pun — seluruh
  /// aduan bernilai "penting" — sehingga lencana prioritas tidak ditampilkan.
  static Color warnaPrioritas(String prioritas) {
    switch (prioritas) {
      case 'darurat':
        return merah;
      case 'penting':
        return peringatan;
      default:
        return teksLembut;
    }
  }

  /// Warna lencana status aduan.
  static Color warnaStatus(String status) {
    switch (status) {
      case 'diterima':
      case 'menunggu_verifikasi': // nama lama
        return peringatan;
      case 'diteruskan':
        return primerTerang;
      case 'dikerjakan':
      case 'diproses': // nama lama
        return ungu;
      case 'ditangguhkan':
        return emasTua;
      case 'selesai':
        return hijau;
      case 'ditolak':
      case 'dibatalkan':
        return merah;
      default:
        return teksLembut;
    }
  }

  /// Label status yang dibaca pengguna. Satu sumber untuk warga, petugas,
  /// dan ketiga halaman dasbor.
  static String labelStatus(String status) {
    switch (status) {
      case 'diterima':
      case 'menunggu_verifikasi':
        return 'Aduan Baru';
      case 'diteruskan':
        return 'Diteruskan ke OPD';
      case 'dikerjakan':
      case 'diproses':
        return 'Dikerjakan';
      case 'ditangguhkan':
        return 'Ditangguhkan';
      case 'selesai':
        return 'Selesai';
      case 'ditolak':
        return 'Ditolak';
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  /// Ikon pendamping status.
  static IconData ikonStatus(String status) {
    switch (status) {
      case 'diterima':
      case 'menunggu_verifikasi':
        return Icons.inbox_outlined;
      case 'diteruskan':
        return Icons.send_outlined;
      case 'dikerjakan':
      case 'diproses':
        return Icons.engineering_outlined;
      case 'ditangguhkan':
        return Icons.pause_circle_outline;
      case 'selesai':
        return Icons.verified_outlined;
      case 'ditolak':
        return Icons.block_outlined;
      case 'dibatalkan':
        return Icons.undo_outlined;
      default:
        return Icons.help_outline;
    }
  }

  /// Urutan status pada chip penyaring dasbor Kominfo.
  static const List<String> statusKominfo = [
    'diterima',
    'diteruskan',
    'dikerjakan',
    'ditangguhkan',
    'selesai',
    'ditolak',
  ];

  /// Urutan status pada chip penyaring dasbor OPD.
  /// Tidak ada "ditolak" — penolakan sepenuhnya kewenangan Dinas Kominfo.
  static const List<String> statusOpd = [
    'diteruskan',
    'dikerjakan',
    'ditangguhkan',
    'selesai',
  ];

  // ---------------------------------------------------------------
  // BENTUK — arah tampilan baru: lebih membulat dan lapang
  // ---------------------------------------------------------------
  static const double radiusKartu = 22;
  static const double radiusField = 16;

  /// Bayangan lebih halus untuk kartu form warga.
  static List<BoxShadow> get bayanganHalus => const [
        BoxShadow(
          color: Color(0x0F103A5E),
          blurRadius: 24,
          offset: Offset(0, 8),
        ),
      ];

  /// Latar bergradasi lembut untuk layar warga.
  static const LinearGradient latarLembut = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFF7FAFE), Color(0xFFEFF4FB)],
  );
}
