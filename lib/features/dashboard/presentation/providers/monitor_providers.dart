// lib/features/dashboard/presentation/providers/monitor_providers.dart

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/supabase_service.dart';
import '../../../../core/services/foto_service.dart';
import '../../../auth/domain/entities/profil.dart';
import '../../../laporan/data/laporan_models.dart';
import '../../../master/presentation/providers/master_providers.dart';

// ============================================================
// REPOSITORY
// ============================================================
class MonitorRepository {
  MonitorRepository(this._c);

  final SupabaseClient _c;

  String get _uid => _c.auth.currentUser?.id ?? '';

  /// Aliran realtime seluruh laporan yang boleh dilihat pengguna.
  /// Cakupannya ditentukan RLS: admin OPD hanya OPD-nya (utama + tag),
  /// admin utama & bupati seluruh kabupaten.
  Stream<List<Laporan>> streamLaporan() => _c
      .from('laporan')
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .map((rows) => rows.map(Laporan.fromMap).toList());

  /// Denyut realtime tabel penugasan — pemicu penyegaran daftar tim.
  Stream<List<Map<String, dynamic>>> denyutPenugasan() =>
      _c.from('laporan_petugas').stream(primaryKey: ['id']);

  Future<Map<String, String>> fotoUtama(List<String> ids) async {
    if (ids.isEmpty) return {};
    final rows = await _c
        .from('laporan_foto')
        .select('laporan_id, url, urutan')
        .inFilter('laporan_id', ids)
        .order('urutan');
    final hasil = <String, String>{};
    for (final r in rows) {
      hasil.putIfAbsent(r['laporan_id'] as String, () => '${r['url']}');
    }
    return hasil;
  }

  Future<List<String>> fotoLaporan(String laporanId) async {
    final rows = await _c
        .from('laporan_foto')
        .select('url, urutan')
        .eq('laporan_id', laporanId)
        .order('urutan');
    return rows.map<String>((r) => '${r['url']}').toList();
  }

  Future<List<Penyelesaian>> penyelesaian(List<String> laporanIds) async {
    if (laporanIds.isEmpty) return const [];
    final rows = await _c
        .from('penyelesaian')
        .select(Penyelesaian.kolomSelect)
        .inFilter('laporan_id', laporanIds)
        .order('created_at', ascending: false);
    return rows.map<Penyelesaian>(Penyelesaian.fromMap).toList();
  }

  /// Pegawai aktif pada satu OPD — calon anggota tim penanganan.
  Future<List<Profil>> pegawaiOpd(String opdId) async {
    // Tidak disaring is_active: admin OPD boleh menugaskan pegawai mana pun
    // yang terdaftar di OPD-nya, aktif atau tidak — pegawai tetap melihat
    // tugasnya begitu mereka masuk ke aplikasi.
    final rows = await _c
        .from('profiles')
        .select(Profil.kolomSelect)
        .eq('opd_id', opdId)
        .eq('role', 'pegawai_opd')
        .order('nama_lengkap');
    return rows.map<Profil>(Profil.fromMap).toList();
  }

  /// Identitas pelapor sebuah aduan (dasbor saja; RLS yang menjaga).
  Future<Map<String, dynamic>?> pelapor(String laporanId) async {
    return _c
        .from('v_laporan_detail')
        .select('pelapor_nama, pelapor_nik, pelapor_hp, pelapor_alamat, '
            'kategori_nama, kategori_ikon, kategori_warna, opd_nama, '
            'kecamatan_nama, desa_nama')
        .eq('id', laporanId)
        .maybeSingle();
  }

  /// Tim pegawai yang ditugaskan pada sebuah aduan.
  Future<List<Map<String, dynamic>>> timPetugas(String laporanId) async {
    final rows = await _c
        .from('laporan_petugas')
        .select('id, petugas_id, peran, ditugaskan_at, diterima_at, '
            'petugas:petugas_id(nama_lengkap, avatar_url, jabatan)')
        .eq('laporan_id', laporanId)
        .order('peran');
    return rows.cast<Map<String, dynamic>>();
  }

  // ---------- TINDAKAN KOMINFO ----------

  /// Verifikasi tanpa disposisi (stempel mutu).
  Future<void> setujui(String laporanId) => _c.from('laporan').update({
        'approved_kominfo': true,
        'approved_by': _uid,
        'approved_at': DateTime.now().toIso8601String(),
        'alasan_penolakan': null,
      }).eq('id', laporanId);

  /// Penolakan — hanya admin utama, dan hanya sebelum aduan didisposisikan.
  Future<void> tolak(String laporanId, String alasan) =>
      _c.rpc('tolak_laporan', params: {
        'p_laporan_id': laporanId,
        'p_alasan': alasan,
      });

  /// Disposisi aduan ke SKPD yang berwenang (hanya admin utama Kominfo).
  Future<void> disposisi(String laporanId, String opdId, {String? catatan}) =>
      _c.rpc('disposisi_laporan', params: {
        'p_laporan_id': laporanId,
        'p_opd_id': opdId,
        'p_catatan': catatan,
      });

  /// Alihkan aduan yang sudah didisposisikan ke OPD lain (admin utama).
  Future<void> alihkanOpd(String laporanId, String opdId) =>
      _c.from('laporan').update({
        'opd_id': opdId,
        'petugas_id': null,
        'assigned_by': null,
        'assigned_at': null,
        'cara_penyelesaian': null,
        'status': 'diteruskan',
      }).eq('id', laporanId);

  // ---------- TINDAKAN ADMIN OPD ----------

  /// Tugaskan satu atau beberapa pegawai. Elemen pertama menjadi ketua tim.
  Future<void> tugaskanTim(String laporanId, List<String> petugasIds) =>
      _c.rpc('tugaskan_petugas', params: {
        'p_laporan_id': laporanId,
        'p_petugas_ids': petugasIds,
      });

  /// Aduan ditangani di kantor, tanpa petugas lapangan.
  Future<void> penyelesaianDiKantor(String laporanId) =>
      _c.rpc('penyelesaian_di_kantor', params: {'p_laporan_id': laporanId});

  /// Penyelesaian di kantor DENGAN bukti — dokumen/tangkapan layar dan
  /// deskripsi, memakai jalur yang sama dengan penyelesaian pegawai
  /// lapangan (insert ke `penyelesaian` + `penyelesaian_foto`), hanya
  /// `jenis = 'kantor'` dan lokasi diambil dari koordinat kantor OPD.
  Future<void> kirimPenyelesaianKantor({
    required String laporanId,
    required String opdId,
    required String deskripsi,
    required double latitude,
    required double longitude,
    required List<FotoTerpilih> foto,
  }) async {
    if (foto.isEmpty) {
      throw Exception('Dokumen/foto bukti penyelesaian wajib dilampirkan.');
    }
    final baris = await _c
        .from('penyelesaian')
        .insert({
          'laporan_id': laporanId,
          'petugas_id': _uid,
          'opd_id': opdId,
          'deskripsi': deskripsi.trim(),
          'latitude': latitude,
          'longitude': longitude,
          'is_final': true,
          'jenis': 'kantor',
        })
        .select('id')
        .single();

    final penyelesaianId = baris['id'] as String;
    const uuid = Uuid();
    final barisFoto = <Map<String, dynamic>>[];
    for (var i = 0; i < foto.length; i++) {
      final f = foto[i];
      final path =
          '$_uid/$penyelesaianId/${uuid.v4()}.${FotoService.ekstensi(f.tipeKonten)}';
      await _c.storage.from(AppConstants.bucketPenyelesaian).uploadBinary(
            path,
            f.bytes,
            fileOptions: FileOptions(contentType: f.tipeKonten, upsert: false),
          );
      final url =
          _c.storage.from(AppConstants.bucketPenyelesaian).getPublicUrl(path);
      barisFoto.add({
        'penyelesaian_id': penyelesaianId,
        'storage_path': path,
        'url': url,
        'urutan': i,
      });
    }
    await _c.from('penyelesaian_foto').insert(barisFoto);
  }

  Future<void> tangguhkan(String laporanId, String alasan) =>
      _c.rpc('tangguhkan_laporan', params: {
        'p_laporan_id': laporanId,
        'p_alasan': alasan,
      });

  Future<void> bukaPenangguhan(String laporanId) =>
      _c.rpc('buka_penangguhan', params: {'p_laporan_id': laporanId});

  Future<void> batalkanPenugasan(String laporanId) async {
    await _c.from('laporan_petugas').delete().eq('laporan_id', laporanId);
    await _c.from('laporan').update({
      'petugas_id': null,
      'assigned_by': null,
      'assigned_at': null,
      'cara_penyelesaian': null,
      'status': 'diteruskan',
    }).eq('id', laporanId);
  }
}

final monitorRepositoryProvider = Provider<MonitorRepository>(
  (ref) => MonitorRepository(ref.watch(supabaseProvider)),
);

// ============================================================
// DATA REALTIME
// ============================================================
final laporanMonitorProvider = StreamProvider<List<Laporan>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(monitorRepositoryProvider).streamLaporan();
});

final denyutPenugasanProvider =
    StreamProvider<List<Map<String, dynamic>>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(monitorRepositoryProvider).denyutPenugasan();
});

final fotoUtamaMonitorProvider =
    FutureProvider<Map<String, String>>((ref) async {
  final laporan = ref.watch(laporanMonitorProvider).valueOrNull ?? const [];
  if (laporan.isEmpty) return {};
  return ref
      .watch(monitorRepositoryProvider)
      .fotoUtama(laporan.take(60).map((l) => l.id).toList());
});

final fotoLaporanMonitorProvider =
    FutureProvider.family<List<String>, String>((ref, laporanId) {
  return ref.watch(monitorRepositoryProvider).fotoLaporan(laporanId);
});

final penyelesaianMonitorProvider =
    FutureProvider<List<Penyelesaian>>((ref) async {
  final laporan = ref.watch(laporanMonitorProvider).valueOrNull ?? const [];
  final terkait = laporan.where((l) => l.selesai || l.dikerjakan);
  if (terkait.isEmpty) return const [];
  return ref
      .watch(monitorRepositoryProvider)
      .penyelesaian(terkait.map((l) => l.id).toList());
});

final pegawaiOpdProvider =
    FutureProvider.family<List<Profil>, String>((ref, opdId) {
  return ref.watch(monitorRepositoryProvider).pegawaiOpd(opdId);
});

/// Identitas pelapor + keterangan aduan untuk halaman detail dasbor.
final pelaporLaporanProvider =
    FutureProvider.family<Map<String, dynamic>?, String>((ref, laporanId) {
  ref.watch(laporanMonitorProvider);
  return ref.watch(monitorRepositoryProvider).pelapor(laporanId);
});

/// Tim pegawai yang ditugaskan pada sebuah aduan.
final timPetugasProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>(
        (ref, laporanId) async {
  ref.watch(denyutPenugasanProvider);
  return ref.watch(monitorRepositoryProvider).timPetugas(laporanId);
});

// ============================================================
// FILTER TAMPILAN
// ============================================================

/// OPD yang dipilih pada dropdown (khusus admin utama). Null = semua OPD.
final opdTerpilihProvider = StateProvider<String?>((ref) => null);

/// Status yang dipilih pada chip filter. Null = semua status.
final statusTerpilihProvider = StateProvider<String?>((ref) => null);

/// Aduan yang masih menunggu disposisi Dinas Kominfo (belum punya SKPD).
/// Diurutkan dari yang paling lama menunggu — prioritas tidak lagi dipakai.
final antrianDisposisiProvider = Provider<List<Laporan>>((ref) {
  final list = ref.watch(laporanMonitorProvider).valueOrNull ?? const [];
  final antre = list.where((l) => l.menungguDisposisi).toList()
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  return antre;
});

final jumlahMenungguDisposisiProvider =
    Provider<int>((ref) => ref.watch(antrianDisposisiProvider).length);

final laporanTersaringProvider = Provider<List<Laporan>>((ref) {
  final semua = ref.watch(laporanMonitorProvider).valueOrNull ?? const [];
  final opd = ref.watch(opdTerpilihProvider);
  final status = ref.watch(statusTerpilihProvider);

  return semua.where((l) {
    if (opd != null && l.opdId != opd) return false;
    if (status != null && !_cocokStatus(l.status, status)) return false;
    return true;
  }).toList();
});

/// Menerima nama lama maupun baru agar data lama tetap tersaring benar.
bool _cocokStatus(String status, String filter) {
  String normal(String s) => switch (s) {
        'menunggu_verifikasi' => 'diterima',
        'diproses' => 'dikerjakan',
        _ => s,
      };
  return normal(status) == normal(filter);
}

// ============================================================
// RINGKASAN ANGKA
// ============================================================
class RingkasanAduan {
  const RingkasanAduan({
    this.total = 0,
    this.aduanBaru = 0,
    this.diteruskan = 0,
    this.dikerjakan = 0,
    this.ditangguhkan = 0,
    this.selesai = 0,
    this.ditolak = 0,
    this.tepatWaktu = 0,
    this.terlambat = 0,
    this.rataJamSelesai = 0,
  });

  final int total;

  /// Di dasbor Kominfo: aduan dari warga yang belum didisposisikan.
  /// Di dasbor OPD: aduan yang baru diteruskan Kominfo (lihat [aduanBaruOpd]).
  final int aduanBaru;
  final int diteruskan;
  final int dikerjakan;
  final int ditangguhkan;
  final int selesai;
  final int ditolak;
  final int tepatWaktu;
  final int terlambat;
  final double rataJamSelesai;

  /// "Aduan baru" dari sudut pandang OPD = yang sudah diteruskan Kominfo.
  int get aduanBaruOpd => diteruskan;

  int get aktif => diteruskan + dikerjakan + ditangguhkan;

  double get persenSelesai => total == 0 ? 0 : selesai / total * 100;

  double get persenTepatWaktu {
    final dinilai = tepatWaktu + terlambat;
    return dinilai == 0 ? 0 : tepatWaktu / dinilai * 100;
  }
}

final ringkasanProvider = Provider<RingkasanAduan>((ref) {
  final list = ref.watch(laporanTersaringProvider);
  if (list.isEmpty) return const RingkasanAduan();

  var baru = 0, diteruskan = 0, dikerjakan = 0, ditangguhkan = 0;
  var selesai = 0, ditolak = 0, tepat = 0, telat = 0;
  var totalMenit = 0, jumlahSelesai = 0;

  for (final l in list) {
    if (l.aduanBaru) {
      baru++;
    } else if (l.diteruskan) {
      diteruskan++;
    } else if (l.dikerjakan) {
      dikerjakan++;
    } else if (l.ditangguhkan) {
      ditangguhkan++;
    } else if (l.selesai) {
      selesai++;
    } else if (l.ditolak) {
      ditolak++;
    }

    if (l.isTepatWaktu == true) tepat++;
    if (l.isTepatWaktu == false) telat++;
    if (l.selesai && l.durasiTotalMenit != null) {
      totalMenit += l.durasiTotalMenit!;
      jumlahSelesai++;
    }
  }

  return RingkasanAduan(
    total: list.length,
    aduanBaru: baru,
    diteruskan: diteruskan,
    dikerjakan: dikerjakan,
    ditangguhkan: ditangguhkan,
    selesai: selesai,
    ditolak: ditolak,
    tepatWaktu: tepat,
    terlambat: telat,
    rataJamSelesai: jumlahSelesai == 0 ? 0 : totalMenit / jumlahSelesai / 60,
  );
});

// ============================================================
// AKSI
// ============================================================
final aksiMonitorProvider =
    AsyncNotifierProvider.autoDispose<AksiMonitor, void>(AksiMonitor.new);

class AksiMonitor extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  MonitorRepository get _repo => ref.read(monitorRepositoryProvider);

  Future<bool> _jalankan(Future<void> Function() aksi) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(aksi);
    return !state.hasError;
  }

  Future<bool> setujui(String id) => _jalankan(() => _repo.setujui(id));

  Future<bool> tolak(String id, String alasan) =>
      _jalankan(() => _repo.tolak(id, alasan));

  Future<bool> disposisi(String id, String opdId, {String? catatan}) =>
      _jalankan(() => _repo.disposisi(id, opdId, catatan: catatan));

  Future<bool> alihkanOpd(String id, String opdId) =>
      _jalankan(() => _repo.alihkanOpd(id, opdId));

  Future<bool> tugaskanTim(String id, List<String> petugasIds) async {
    final ok = await _jalankan(() => _repo.tugaskanTim(id, petugasIds));
    if (ok) ref.invalidate(timPetugasProvider(id));
    return ok;
  }

  Future<bool> penyelesaianDiKantor(String id) async {
    final ok = await _jalankan(() => _repo.penyelesaianDiKantor(id));
    if (ok) ref.invalidate(timPetugasProvider(id));
    return ok;
  }

  Future<bool> kirimPenyelesaianKantor({
    required String laporanId,
    required String opdId,
    required String deskripsi,
    required double latitude,
    required double longitude,
    required List<FotoTerpilih> foto,
  }) async {
    final ok = await _jalankan(() => _repo.kirimPenyelesaianKantor(
          laporanId: laporanId,
          opdId: opdId,
          deskripsi: deskripsi,
          latitude: latitude,
          longitude: longitude,
          foto: foto,
        ));
    if (ok) ref.invalidate(timPetugasProvider(laporanId));
    return ok;
  }

  Future<bool> tangguhkan(String id, String alasan) =>
      _jalankan(() => _repo.tangguhkan(id, alasan));

  Future<bool> bukaPenangguhan(String id) =>
      _jalankan(() => _repo.bukaPenangguhan(id));

  Future<bool> batalkanPenugasan(String id) async {
    final ok = await _jalankan(() => _repo.batalkanPenugasan(id));
    if (ok) ref.invalidate(timPetugasProvider(id));
    return ok;
  }
}

String pesanMonitorError(Object error) {
  final teks = error.toString();
  if (teks.contains('row-level security')) {
    return 'Anda tidak memiliki izin untuk tindakan ini.';
  }
  final i = teks.indexOf('message: ');
  if (i >= 0) {
    final sisa = teks.substring(i + 9);
    final j = sisa.indexOf(',');
    return j > 0 ? sisa.substring(0, j) : sisa;
  }
  return teks.startsWith('Exception: ') ? teks.substring(11) : teks;
}

// ============================================================
// STATISTIK PER OPD (dihitung dari aliran realtime)
// ============================================================
class StatOpd {
  const StatOpd({
    required this.opdId,
    required this.nama,
    required this.singkatan,
    required this.total,
    required this.selesai,
    required this.aktif,
    required this.totalMenit,
    required this.jumlahBerdurasi,
  });

  final String opdId;
  final String nama;
  final String singkatan;
  final int total;
  final int selesai;
  final int aktif;
  final int totalMenit;
  final int jumlahBerdurasi;

  double get rataJam =>
      jumlahBerdurasi == 0 ? 0 : totalMenit / jumlahBerdurasi / 60;

  double get persenSelesai => total == 0 ? 0 : selesai / total * 100;
}

final statistikOpdProvider = Provider<List<StatOpd>>((ref) {
  final list = ref.watch(laporanTersaringProvider);
  final opdList = ref.watch(opdListProvider).valueOrNull ?? const [];
  if (list.isEmpty) return const [];

  final nama = <String, String>{};
  final singkat = <String, String>{};
  for (final o in opdList) {
    nama[o.id] = o.nama;
    singkat[o.id] = o.tampil;
  }

  final total = <String, int>{};
  final selesai = <String, int>{};
  final aktif = <String, int>{};
  final menit = <String, int>{};
  final berdurasi = <String, int>{};

  for (final l in list) {
    final opdId = l.opdId;
    if (opdId == null) continue; // belum didisposisikan

    total[opdId] = (total[opdId] ?? 0) + 1;
    if (l.selesai) {
      selesai[opdId] = (selesai[opdId] ?? 0) + 1;
      if (l.durasiTotalMenit != null) {
        menit[opdId] = (menit[opdId] ?? 0) + l.durasiTotalMenit!;
        berdurasi[opdId] = (berdurasi[opdId] ?? 0) + 1;
      }
    } else if (l.diteruskan || l.dikerjakan || l.ditangguhkan) {
      aktif[opdId] = (aktif[opdId] ?? 0) + 1;
    }
  }

  final hasil = total.keys
      .map(
        (id) => StatOpd(
          opdId: id,
          nama: nama[id] ?? 'OPD',
          singkatan: singkat[id] ?? '-',
          total: total[id] ?? 0,
          selesai: selesai[id] ?? 0,
          aktif: aktif[id] ?? 0,
          totalMenit: menit[id] ?? 0,
          jumlahBerdurasi: berdurasi[id] ?? 0,
        ),
      )
      .toList()
    ..sort((a, b) => b.total.compareTo(a.total));

  return hasil;
});

/// OPD dengan durasi penyelesaian tercepat (minimal 1 aduan selesai).
final opdTercepatProvider = Provider<List<StatOpd>>((ref) {
  final stat = ref
      .watch(statistikOpdProvider)
      .where((s) => s.jumlahBerdurasi > 0)
      .toList()
    ..sort((a, b) => a.rataJam.compareTo(b.rataJam));
  return stat;
});

/// Sebaran jumlah aduan per kategori.
final sebaranJenisProvider = Provider<List<(String, int)>>((ref) {
  final list = ref.watch(laporanTersaringProvider);
  final kategoriList = ref.watch(kategoriListProvider).valueOrNull ?? const [];
  final nama = {for (final k in kategoriList) k.id: k.nama};

  final hitung = <String, int>{};
  for (final l in list) {
    final n = nama[l.kategoriId] ?? l.kategoriNama ?? 'Lainnya';
    hitung[n] = (hitung[n] ?? 0) + 1;
  }
  final hasil = hitung.entries.map((e) => (e.key, e.value)).toList()
    ..sort((a, b) => b.$2.compareTo(a.$2));
  return hasil;
});

/// Empat foto aduan terbaru.
final fotoTerbaruProvider = Provider<List<(Laporan, String)>>((ref) {
  final list = ref.watch(laporanTersaringProvider);
  final foto = ref.watch(fotoUtamaMonitorProvider).valueOrNull ?? const {};
  final hasil = <(Laporan, String)>[];
  for (final l in list) {
    final url = foto[l.id];
    if (url != null && url.isNotEmpty) hasil.add((l, url));
    if (hasil.length == 4) break;
  }
  return hasil;
});
