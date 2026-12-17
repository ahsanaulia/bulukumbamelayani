-- ============================================================================
-- LAPOR BULUKUMBA — 02. PROFILES (identitas + role)
-- Login masyarakat: NIK + password  → email sintetis <nik>@warga.laporbulukumba.id
-- Login pegawai/admin: email dinas
-- ============================================================================

create table if not exists public.profiles (
  id             uuid primary key references auth.users(id) on delete cascade,
  role           app_role not null default 'masyarakat',

  -- identitas
  nik            text unique,          -- 16 digit, wajib untuk masyarakat
  nip            text unique,          -- untuk pegawai/admin OPD
  nama_lengkap   text not null,
  avatar_url     text,
  jenis_kelamin  jenis_kelamin,
  tanggal_lahir  date,
  no_hp          text,
  email          text,

  -- alamat
  alamat         text,
  rt             text,
  rw             text,
  desa_id        uuid references public.desa(id) on delete set null,
  kecamatan_id   uuid references public.kecamatan(id) on delete set null,

  -- atribut segmentasi (untuk targeting ucapan bupati)
  pekerjaan_id   uuid references public.pekerjaan(id) on delete set null,
  pekerjaan_lain text,

  -- kepegawaian (pegawai_opd / admin_opd)
  opd_id         uuid references public.opd(id) on delete restrict,
  jabatan        text,

  -- kontrol
  is_active      boolean not null default true,
  is_verified    boolean not null default false,   -- verifikasi NIK oleh admin
  fcm_token      text,
  last_login_at  timestamptz,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),

  constraint chk_nik_16 check (nik is null or nik ~ '^[0-9]{16}$'),
  constraint chk_masyarakat_nik check (role <> 'masyarakat' or nik is not null),
  constraint chk_pegawai_opd check (role not in ('pegawai_opd','admin_opd') or opd_id is not null)
);

create index if not exists idx_profiles_role      on public.profiles(role);
create index if not exists idx_profiles_opd       on public.profiles(opd_id);
create index if not exists idx_profiles_desa      on public.profiles(desa_id);
create index if not exists idx_profiles_kecamatan on public.profiles(kecamatan_id);
create index if not exists idx_profiles_pekerjaan on public.profiles(pekerjaan_id);
create index if not exists idx_profiles_nama_trgm on public.profiles using gin (nama_lengkap gin_trgm_ops);

comment on table public.profiles is 'Satu tabel untuk semua role. Shell aplikasi (masyarakat / pegawai / dashboard OPD / dashboard KOMINFO) ditentukan dari kolom role saat login.';
