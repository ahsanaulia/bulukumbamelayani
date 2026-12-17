-- ============================================================================
-- LAPOR BULUKUMBA — 21. ENUM CHAT: tambah jalur pegawai_admin
--
-- Jalankan SENDIRI, SEBELUM 22. Aman diulang.
-- ============================================================================
alter type jenis_percakapan add value if not exists 'pegawai_admin';

select 'Migrasi 21 selesai.' as pesan;
