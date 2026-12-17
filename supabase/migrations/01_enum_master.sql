-- ============================================================================
-- LAPOR BULUKUMBA — 01. EXTENSIONS, ENUM, TABEL MASTER
-- Jalankan berurutan 01 → 08 di Supabase SQL Editor
-- ============================================================================

create extension if not exists "pgcrypto";
create extension if not exists "pg_trgm";

-- ---------------------------------------------------------------------------
-- ENUM
-- ---------------------------------------------------------------------------
do $$
begin
  if not exists (select 1 from pg_type where typname = 'app_role') then
    create type app_role as enum (
      'masyarakat',   -- warga pengguna aplikasi android
      'pegawai_opd',  -- staff pelaksana penyelesaian laporan
      'admin_opd',    -- admin dashboard OPD
      'admin_utama',  -- admin KOMINFO (super admin)
      'bupati'        -- read-only seluruh kabupaten
    );
  end if;

  if not exists (select 1 from pg_type where typname = 'prioritas_laporan') then
    create type prioritas_laporan as enum ('umum','penting','darurat');
  end if;

  if not exists (select 1 from pg_type where typname = 'status_laporan') then
    create type status_laporan as enum (
      'menunggu_verifikasi', -- baru masuk, belum diapprove KOMINFO
      'ditolak',             -- ditolak KOMINFO
      'diteruskan',          -- approved, sudah di meja OPD, belum ada petugas
      'diproses',            -- petugas ditugaskan / sedang dikerjakan
      'selesai',             -- ada penyelesaian final + foto + lat/long
      'dibatalkan'           -- dibatalkan pelapor
    );
  end if;

  if not exists (select 1 from pg_type where typname = 'jenis_kelamin') then
    create type jenis_kelamin as enum ('L','P');
  end if;

  if not exists (select 1 from pg_type where typname = 'jenis_informasi') then
    create type jenis_informasi as enum ('umum','pembangunan');
  end if;

  if not exists (select 1 from pg_type where typname = 'tipe_ucapan') then
    create type tipe_ucapan as enum ('personal','komunal','broadcast');
  end if;

  if not exists (select 1 from pg_type where typname = 'jenis_opd') then
    create type jenis_opd as enum (
      'sekretariat','dinas','badan','kantor','kecamatan',
      'rumah_sakit','puskesmas','bumd','lainnya'
    );
  end if;
end$$;

-- ---------------------------------------------------------------------------
-- DAERAH  (identitas kabupaten — state global aplikasi, tabel berdiri sendiri)
-- ---------------------------------------------------------------------------
create table if not exists public.daerah (
  id                uuid primary key default gen_random_uuid(),
  nama_kabupaten    text not null,
  logo_url          text,
  nama_aplikasi     text not null,
  nama_bupati       text,
  panggilan_bupati  text,
  foto_bupati_url   text,
  nama_wakil_bupati text,
  foto_wakil_url    text,
  motto             text,
  warna_primer      text default '#1B5E20',
  is_active         boolean not null default true,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);
comment on table public.daerah is 'Identitas kabupaten. Hanya 1 baris aktif; dibaca semua role sebagai state aplikasi.';

-- ---------------------------------------------------------------------------
-- WILAYAH
-- ---------------------------------------------------------------------------
create table if not exists public.kecamatan (
  id         uuid primary key default gen_random_uuid(),
  kode       text unique,
  nama       text not null,
  is_active  boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.desa (
  id           uuid primary key default gen_random_uuid(),
  kecamatan_id uuid not null references public.kecamatan(id) on delete restrict,
  kode         text unique,
  nama         text not null,
  jenis        text not null default 'desa' check (jenis in ('desa','kelurahan')),
  is_active    boolean not null default true,
  created_at   timestamptz not null default now(),
  unique (kecamatan_id, nama)
);
create index if not exists idx_desa_kecamatan on public.desa(kecamatan_id);

-- ---------------------------------------------------------------------------
-- PEKERJAAN (master, dipakai saat registrasi masyarakat & targeting ucapan)
-- ---------------------------------------------------------------------------
create table if not exists public.pekerjaan (
  id         uuid primary key default gen_random_uuid(),
  nama       text not null unique,
  urutan     int not null default 0,
  is_active  boolean not null default true,
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- OPD (Dinas / Instansi / RS / Kecamatan dsb)
-- ---------------------------------------------------------------------------
create table if not exists public.opd (
  id           uuid primary key default gen_random_uuid(),
  kode         text unique,
  nama         text not null,
  singkatan    text,
  jenis        jenis_opd not null default 'dinas',
  logo_url     text,
  alamat       text,
  telepon      text,
  email        text,
  kepala       text,
  -- KOMINFO = admin utama; dashboard-nya juga dipakai Bupati
  is_kominfo   boolean not null default false,
  -- OPD yang bisa di-tag sebagai OPD pendukung oleh masyarakat
  bisa_ditag   boolean not null default true,
  latitude     double precision,
  longitude    double precision,
  urutan       int not null default 0,
  is_active    boolean not null default true,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);
create unique index if not exists uq_opd_kominfo
  on public.opd (is_kominfo) where is_kominfo = true;

-- ---------------------------------------------------------------------------
-- JENIS LAPORAN (dinamis → tampil sebagai card menu di aplikasi masyarakat)
-- ---------------------------------------------------------------------------
create table if not exists public.jenis_laporan (
  id          uuid primary key default gen_random_uuid(),
  nama        text not null,
  deskripsi   text,
  icon_url    text,
  warna       text default '#1B5E20',
  opd_id      uuid not null references public.opd(id) on delete restrict,
  -- SLA target penyelesaian dalam jam, per prioritas
  sla_darurat_jam int not null default 24,
  sla_penting_jam int not null default 72,
  sla_umum_jam    int not null default 168,
  urutan      int not null default 0,
  is_active   boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index if not exists idx_jenis_laporan_opd on public.jenis_laporan(opd_id);
comment on column public.jenis_laporan.opd_id is 'OPD penanggung jawab utama untuk jenis laporan ini.';
