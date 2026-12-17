// lib/core/services/foto_service.dart

import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Satu foto yang siap dikirim (bekerja di Android maupun web).
class FotoTerpilih {
  const FotoTerpilih({
    required this.bytes,
    required this.namaFile,
    required this.tipeKonten,
  });

  final Uint8List bytes;
  final String namaFile;
  final String tipeKonten;

  int get ukuranKb => (bytes.lengthInBytes / 1024).round();
}

class FotoService {
  const FotoService._();

  static final ImagePicker _picker = ImagePicker();

  static const int maksFoto = 4;

  static Future<FotoTerpilih?> dariKamera() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 70,
      maxWidth: 1600,
      preferredCameraDevice: CameraDevice.rear,
    );
    return file == null ? null : _konversi(file);
  }

  static Future<List<FotoTerpilih>> dariGaleri({int sisa = maksFoto}) async {
    if (sisa <= 0) return const [];
    final files = await _picker.pickMultiImage(
      imageQuality: 70,
      maxWidth: 1600,
      limit: sisa,
    );
    final hasil = <FotoTerpilih>[];
    for (final f in files.take(sisa)) {
      hasil.add(await _konversi(f));
    }
    return hasil;
  }

  static Future<FotoTerpilih> _konversi(XFile file) async {
    final bytes = await file.readAsBytes();
    final nama = file.name.isEmpty ? 'foto.jpg' : file.name;
    return FotoTerpilih(
      bytes: bytes,
      namaFile: nama,
      tipeKonten: file.mimeType ?? _tipeDariNama(nama),
    );
  }

  static String _tipeDariNama(String nama) {
    final n = nama.toLowerCase();
    if (n.endsWith('.png')) return 'image/png';
    if (n.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  /// Ekstensi file untuk disimpan di Supabase Storage.
  static String ekstensi(String tipeKonten) {
    switch (tipeKonten) {
      case 'image/png':
        return 'png';
      case 'image/webp':
        return 'webp';
      default:
        return 'jpg';
    }
  }
}
