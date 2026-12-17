-- ============================================================================
-- LAPOR BULUKUMBA — 18. ENUM CHAT: TAMBAH JALUR OPD↔WARGA & PETUGAS↔WARGA
--
-- Jalankan SENDIRI, SEBELUM 19 (enum tidak boleh ditambah nilai dalam
-- transaksi yang sama dengan kode yang memakainya). Aman diulang.
-- ============================================================================
alter type jenis_percakapan add value if not exists 'opd_warga';
alter type jenis_percakapan add value if not exists 'petugas_warga';

select 'Migrasi 18 selesai.' as pesan;
