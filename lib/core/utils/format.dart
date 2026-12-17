// lib/core/utils/format.dart

const List<String> _namaBulan = [
  '',
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// 28 Agustus 2026
String tanggalIndo(DateTime? t) {
  if (t == null) return '-';
  final l = t.toLocal();
  return '${l.day} ${_namaBulan[l.month]} ${l.year}';
}

/// 28 Agustus 2026, 14:05
String tanggalJamIndo(DateTime? t) {
  if (t == null) return '-';
  final l = t.toLocal();
  final jam = l.hour.toString().padLeft(2, '0');
  final menit = l.minute.toString().padLeft(2, '0');
  return '${tanggalIndo(l)}, $jam:$menit';
}

/// "3 jam lalu", "kemarin", "2 minggu lalu"
String waktuLalu(DateTime? t) {
  if (t == null) return '-';
  final selisih = DateTime.now().difference(t.toLocal());
  if (selisih.inMinutes < 1) return 'baru saja';
  if (selisih.inMinutes < 60) return '${selisih.inMinutes} menit lalu';
  if (selisih.inHours < 24) return '${selisih.inHours} jam lalu';
  if (selisih.inDays == 1) return 'kemarin';
  if (selisih.inDays < 7) return '${selisih.inDays} hari lalu';
  if (selisih.inDays < 30) return '${(selisih.inDays / 7).floor()} minggu lalu';
  if (selisih.inDays < 365) return '${(selisih.inDays / 30).floor()} bulan lalu';
  return tanggalIndo(t);
}

/// 125 menit → "2 jam 5 menit"
String durasiMenit(int? menit) {
  if (menit == null) return '-';
  if (menit < 60) return '$menit menit';
  final jam = menit ~/ 60;
  final sisa = menit % 60;
  if (jam < 24) return sisa == 0 ? '$jam jam' : '$jam jam $sisa menit';
  final hari = jam ~/ 24;
  final sisaJam = jam % 24;
  return sisaJam == 0 ? '$hari hari' : '$hari hari $sisaJam jam';
}

/// "sisa 3 jam 20 menit" / "lewat 2 hari"
String sisaWaktu(DateTime batas) {
  final selisih = batas.toLocal().difference(DateTime.now());
  if (selisih.isNegative) {
    return 'lewat ${durasiMenit(selisih.abs().inMinutes)}';
  }
  return 'sisa ${durasiMenit(selisih.inMinutes)}';
}
