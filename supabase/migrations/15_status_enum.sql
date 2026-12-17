-- ============================================================================
-- LAPOR BULUKUMBA — 15. PENAMAAN ULANG STATUS ADUAN
--
--   menunggu_verifikasi  →  diterima        (label layar: "Aduan baru")
--   diproses             →  dikerjakan
--   (baru)                  ditangguhkan
--
-- PENTING — JALANKAN FILE INI SENDIRIAN, lalu tekan RUN sekali lagi untuk
-- file 16. PostgreSQL tidak mengizinkan nilai enum yang baru ditambahkan
-- dipakai pada transaksi yang sama, sedangkan file 16 memakainya.
--
-- Aman dijalankan ulang.
-- ============================================================================

do $$
begin
  if exists (select 1 from pg_enum e join pg_type t on t.oid = e.enumtypid
             where t.typname = 'status_laporan' and e.enumlabel = 'menunggu_verifikasi') then
    alter type status_laporan rename value 'menunggu_verifikasi' to 'diterima';
  end if;

  if exists (select 1 from pg_enum e join pg_type t on t.oid = e.enumtypid
             where t.typname = 'status_laporan' and e.enumlabel = 'diproses') then
    alter type status_laporan rename value 'diproses' to 'dikerjakan';
  end if;
end$$;

-- Nilai baru. ADD VALUE harus di luar DO-block agar PostgreSQL 16 menerimanya.
alter type status_laporan add value if not exists 'ditangguhkan' after 'dikerjakan';

-- Jenis percakapan untuk fitur chat (file 17) — ditaruh di sini karena
-- pembuatan type juga tidak boleh satu transaksi dengan pemakaiannya.
do $$
begin
  if not exists (select 1 from pg_type where typname = 'jenis_percakapan') then
    create type jenis_percakapan as enum ('warga_kominfo', 'kominfo_opd');
  end if;
end$$;

select 'Migrasi 15 selesai. Sekarang jalankan 16_arsitektur_opd.sql.' as pesan;
