# Upgrade Flutter & Dependencies — Desember 2026

## Versi Flutter

| Komponen | Sebelum | Sesudah |
|---|---|---|
| Flutter | 3.38.7 (stable) | **3.50.1** (stable) |
| Dart | - | **3.14.0** |
| DevTools | - | **2.61.0** |

## Android Toolchain

| Komponen | Sebelum | Sesudah |
|---|---|---|
| Android Gradle Plugin (AGP) | 8.11.1 | **9.3.1** |
| Gradle | 8.14 | **9.5.0** |
| Kotlin Gradle Plugin | 2.2.20 | **2.4.20** |

> Wajib naik karena Flutter 3.50 menaikkan versi minimum (AGP ≥9.1.1, Gradle ≥9.3.1, Kotlin ≥2.4.10).

## Library Upgrade / Perubahan

| Package | Perubahan | Keterangan |
|---|---|---|
| `material_ui` | **baru ditambahkan** `^0.0.1` | Pengganti `package:flutter/material.dart` yang deprecated sejak Flutter 3.50. Import diganti ke `package:material_ui/material_ui.dart` di seluruh project (47 file). |
| `camera` | **dihapus** (`^0.10.5+9`) | Tidak dipakai di kode (capture foto via `image_picker`), dihapus sebagai cleanup. |
| `flutter_map` | tetap `^7.0.2` (resolved 7.0.2) | Tidak ada perubahan API yang berdampak, tidak perlu upgrade. |
| `google_sign_in` | tetap `^6.2.2` (resolved 6.3.0) | Masih kompatibel. Catatan: Android native Google Sign-In lama sudah deprecated (belum ada tanggal sunset pasti); `google_sign_in` v7.x (Credential Manager) adalah breaking change, perlu migrasi terpisah di kemudian hari. |
| `flutter_riverpod` | - | 2.6.1 (tidak diubah) |
| `supabase_flutter` | - | 2.15.2 (tidak diubah) |

## Lint/Deprecation Fix

- 47 file: import `flutter/material.dart` → `material_ui/material_ui.dart`
- 5 lokasi: `if (x != null) 'k': x` → null-aware element `'k': ?x` / `...?list`
