// lib/core/services/lokasi_service.dart

import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class LokasiGagal implements Exception {
  const LokasiGagal(this.pesan, {this.bukaPengaturan = false});

  final String pesan;

  /// true bila pengguna perlu membuka pengaturan aplikasi secara manual.
  final bool bukaPengaturan;

  @override
  String toString() => pesan;
}

class TitikLokasi {
  const TitikLokasi({
    required this.latitude,
    required this.longitude,
    this.akurasiMeter,
    this.alamat,
  });

  final double latitude;
  final double longitude;
  final double? akurasiMeter;
  final String? alamat;

  String get koordinat =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

  TitikLokasi salin({String? alamat}) => TitikLokasi(
        latitude: latitude,
        longitude: longitude,
        akurasiMeter: akurasiMeter,
        alamat: alamat ?? this.alamat,
      );
}

class LokasiService {
  const LokasiService._();

  /// Ambil titik GPS perangkat. Melempar [LokasiGagal] bila layanan mati
  /// atau izin ditolak.
  static Future<TitikLokasi> ambilPosisi() async {
    if (!kIsWeb && !await Geolocator.isLocationServiceEnabled()) {
      throw const LokasiGagal(
        'Layanan lokasi (GPS) perangkat mati. Aktifkan terlebih dahulu.',
      );
    }

    var izin = await Geolocator.checkPermission();
    if (izin == LocationPermission.denied) {
      izin = await Geolocator.requestPermission();
    }
    if (izin == LocationPermission.deniedForever) {
      throw const LokasiGagal(
        'Izin lokasi diblokir permanen. Buka Pengaturan aplikasi lalu '
        'izinkan akses lokasi.',
        bukaPengaturan: true,
      );
    }
    if (izin == LocationPermission.denied) {
      throw const LokasiGagal(
        'Izin lokasi ditolak. Laporan wajib menyertakan titik lokasi.',
      );
    }

    final posisi = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 25),
      ),
    );

    final titik = TitikLokasi(
      latitude: posisi.latitude,
      longitude: posisi.longitude,
      akurasiMeter: posisi.accuracy,
    );

    final alamat = await _alamatDari(posisi.latitude, posisi.longitude);
    return alamat == null ? titik : titik.salin(alamat: alamat);
  }

  /// Reverse geocoding. Tidak tersedia di web — dikembalikan null.
  static Future<String?> _alamatDari(double lat, double lng) async {
    if (kIsWeb) return null;
    try {
      final hasil = await placemarkFromCoordinates(lat, lng);
      if (hasil.isEmpty) return null;
      final p = hasil.first;
      final bagian = <String>[
        if (p.street?.isNotEmpty == true) p.street!,
        if (p.subLocality?.isNotEmpty == true) p.subLocality!,
        if (p.locality?.isNotEmpty == true) p.locality!,
        if (p.subAdministrativeArea?.isNotEmpty == true)
          p.subAdministrativeArea!,
      ];
      return bagian.isEmpty ? null : bagian.join(', ');
    } catch (_) {
      return null;
    }
  }

  static Future<void> bukaPengaturanAplikasi() =>
      Geolocator.openAppSettings();

  static Future<void> bukaPengaturanLokasi() =>
      Geolocator.openLocationSettings();
}
