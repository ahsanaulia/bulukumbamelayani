// lib/shared/widgets/logo_daerah.dart

import 'package:material_ui/material_ui.dart';

/// Logo kabupaten yang selalu tampil utuh sesuai rasio aslinya.
///
/// Tinggi dikunci lewat [tinggi]; lebar mengikuti rasio gambar — jadi logo
/// perisai yang lebih tinggi daripada lebar tidak terpotong. Latar (bila
/// [latar] diisi) berbentuk persegi membulat, bukan lingkaran, agar tidak
/// memotong sudut logo.
class LogoDaerah extends StatelessWidget {
  const LogoDaerah({
    super.key,
    this.url,
    this.tinggi = 80,
    this.latar,
    this.warnaIkon = Colors.white,
    this.radius,
    this.maksRasio = 2.2,
  });

  final String? url;

  /// Tinggi logo dalam piksel logis.
  final double tinggi;

  /// Warna latar di belakang logo. Null = tanpa latar.
  final Color? latar;

  /// Warna ikon cadangan bila logo belum diisi atau gagal dimuat.
  final Color warnaIkon;

  final double? radius;

  /// Batas lebar maksimum sebagai kelipatan [tinggi] (untuk logo memanjang).
  final double maksRasio;

  @override
  Widget build(BuildContext context) {
    final ikon = Icon(
      Icons.account_balance,
      size: tinggi * 0.66,
      color: warnaIkon,
    );

    final gambar = url == null || url!.isEmpty
        ? ikon
        : Image.network(
            url!,
            height: tinggi,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, _, _) => ikon,
          );

    final isi = SizedBox(height: tinggi, child: Center(child: gambar));

    if (latar == null) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: tinggi * maksRasio),
        child: isi,
      );
    }

    final jeda = tinggi * 0.14;
    return Container(
      padding: EdgeInsets.all(jeda),
      constraints: BoxConstraints(maxWidth: tinggi * maksRasio + jeda * 2),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(radius ?? tinggi * 0.26),
      ),
      child: isi,
    );
  }
}
