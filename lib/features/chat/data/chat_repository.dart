// lib/features/chat/data/chat_repository.dart
//
// Chat memakai Supabase Realtime (postgres_changes lewat `stream()`),
// BUKAN polling. Alasannya dicatat di dokumen arsitektur: polling 10 detik
// berarti ribuan permintaan per pengguna per hari, boros kuota dan baterai,
// sementara `stream()` sudah menjadi pola seluruh modul lain dan menghormati
// RLS sehingga tiap pihak hanya menerima utasnya sendiri.

import 'package:supabase_flutter/supabase_flutter.dart';

import 'chat_models.dart';

class ChatGagal implements Exception {
  const ChatGagal(this.pesan);
  final String pesan;
  @override
  String toString() => pesan;
}

class ChatRepository {
  ChatRepository(this._client);
  final SupabaseClient _client;

  // ------------------------------------------------------------
  // UTAS
  // ------------------------------------------------------------

  /// Utas milik pengguna yang sedang masuk (warga atau admin OPD).
  /// Dibuat otomatis oleh basis data bila belum ada.
  Future<String> utasSaya() async {
    final id = await _client.rpc('percakapan_saya');
    return '$id';
  }

  /// Utas Kominfo ke sebuah OPD (dipanggil dari dasbor Kominfo).
  Future<String> utasOpd(String opdId) async {
    final id = await _client.rpc('percakapan_opd', params: {'p_opd_id': opdId});
    return '$id';
  }

  /// Utas admin OPD ↔ warga pelapor untuk satu laporan. Dibuat bila belum
  /// ada. Dipanggil oleh admin OPD atau oleh warga pelapor sendiri.
  Future<String> bukaOpdWarga(String laporanId) async {
    final id = await _client
        .rpc('percakapan_opd_warga', params: {'p_laporan_id': laporanId});
    return '$id';
  }

  /// Utas tim petugas ↔ warga pelapor untuk satu laporan. Dibuat bila belum
  /// ada. Dipanggil oleh petugas yang ditugaskan atau oleh warga pelapor.
  Future<String> bukaPetugasWarga(String laporanId) async {
    final id = await _client
        .rpc('percakapan_petugas_warga', params: {'p_laporan_id': laporanId});
    return '$id';
  }

  /// Denyut realtime seluruh utas yang boleh dilihat pengguna.
  /// Dipakai sebagai pemicu penyegaran daftar dan lencana belum dibaca.
  Stream<List<Map<String, dynamic>>> denyutPercakapan() {
    return _client
        .from('percakapan')
        .stream(primaryKey: ['id'])
        .order('pesan_terakhir_at', ascending: false);
  }

  /// Daftar utas lengkap dengan nama lawan bicara (butuh join → bukan stream).
  Future<List<Percakapan>> daftarUtas({String? jenis}) async {
    var q = _client.from('v_percakapan').select();
    if (jenis != null) q = q.eq('jenis', jenis);
    final rows = await q.order('pesan_terakhir_at', ascending: false);
    return rows.map<Percakapan>(Percakapan.fromMap).toList();
  }

  Future<Percakapan?> utas(String percakapanId) async {
    final row = await _client
        .from('v_percakapan')
        .select()
        .eq('id', percakapanId)
        .maybeSingle();
    return row == null ? null : Percakapan.fromMap(row);
  }

  // ------------------------------------------------------------
  // PESAN
  // ------------------------------------------------------------

  /// Aliran realtime isi satu utas. Baris `pesan` sudah lengkap sendiri,
  /// jadi tidak perlu pengambilan ulang seperti pada daftar aduan.
  Stream<List<Pesan>> streamPesan(String percakapanId) {
    return _client
        .from('pesan')
        .stream(primaryKey: ['id'])
        .eq('percakapan_id', percakapanId)
        .order('created_at', ascending: true) // lama di atas, terbaru di bawah
        .map((rows) => rows.map(Pesan.fromMap).toList());
  }

  Future<void> kirim(String percakapanId, String isi) async {
    if (isi.trim().isEmpty) {
      throw const ChatGagal('Pesan tidak boleh kosong.');
    }
    await _client.rpc('kirim_pesan', params: {
      'p_percakapan_id': percakapanId,
      'p_isi': isi.trim(),
    });
  }

  Future<void> tandaiDibaca(String percakapanId) async {
    await _client.rpc('tandai_percakapan_dibaca',
        params: {'p_percakapan_id': percakapanId});
  }
}
