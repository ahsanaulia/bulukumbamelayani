-- ============================================================================
-- LAPOR BULUKUMBA — 04. INFORMASI, UCAPAN BUPATI, NOTIFIKASI
-- ============================================================================

-- ---------------------------------------------------------------------------
-- INFORMASI UMUM & PEMBANGUNAN (card di beranda masyarakat)
-- ---------------------------------------------------------------------------
create table if not exists public.informasi (
  id           uuid primary key default gen_random_uuid(),
  jenis        jenis_informasi not null default 'umum',
  judul        text not null,
  ringkasan    text,
  isi          text not null,
  cover_url    text,
  gambar_urls  text[] not null default '{}',
  opd_id       uuid references public.opd(id) on delete set null,
  penulis_id   uuid references public.profiles(id) on delete set null,
  -- opsional: batasi tampil hanya untuk wilayah tertentu
  kecamatan_id uuid references public.kecamatan(id) on delete set null,
  desa_id      uuid references public.desa(id) on delete set null,
  is_pinned    boolean not null default false,
  is_published boolean not null default false,
  published_at timestamptz,
  views        integer not null default 0,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);
create index if not exists idx_informasi_jenis on public.informasi(jenis, is_published, published_at desc);

-- ---------------------------------------------------------------------------
-- UCAPAN BUPATI
-- target (jsonb) contoh:
--   {"profile_ids":["uuid"]}                                  → personal
--   {"desa_ids":["uuid"],"gender":"P","usia_min":17,"usia_max":40,
--    "kecamatan_ids":[],"pekerjaan_ids":[]}                    → komunal
--   {}                                                         → broadcast semua warga
-- ---------------------------------------------------------------------------
create table if not exists public.ucapan (
  id            uuid primary key default gen_random_uuid(),
  tipe          tipe_ucapan not null default 'broadcast',
  judul         text not null,
  isi           text not null,
  media_url     text,                 -- gambar / video ucapan
  audio_url     text,
  target        jsonb not null default '{}'::jsonb,
  jadwal_kirim  timestamptz,
  is_published  boolean not null default false,
  published_at  timestamptz,
  created_by    uuid references public.profiles(id) on delete set null,
  total_penerima integer not null default 0,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);
create index if not exists idx_ucapan_publish on public.ucapan(is_published, published_at desc);
create index if not exists idx_ucapan_target on public.ucapan using gin (target);

create table if not exists public.ucapan_penerima (
  id          uuid primary key default gen_random_uuid(),
  ucapan_id   uuid not null references public.ucapan(id) on delete cascade,
  profile_id  uuid not null references public.profiles(id) on delete cascade,
  is_read     boolean not null default false,
  read_at     timestamptz,
  created_at  timestamptz not null default now(),
  unique (ucapan_id, profile_id)
);
create index if not exists idx_ucapan_penerima_profile
  on public.ucapan_penerima(profile_id, is_read, created_at desc);

-- ---------------------------------------------------------------------------
-- NOTIFIKASI (in-app; payload untuk push FCM)
-- ---------------------------------------------------------------------------
create table if not exists public.notifikasi (
  id          uuid primary key default gen_random_uuid(),
  profile_id  uuid not null references public.profiles(id) on delete cascade,
  judul       text not null,
  isi         text not null,
  tipe        text not null default 'umum',   -- laporan | penyelesaian | ucapan | informasi | umum
  ref_id      uuid,                            -- id laporan / ucapan / informasi terkait
  ref_tabel   text,
  is_read     boolean not null default false,
  read_at     timestamptz,
  created_at  timestamptz not null default now()
);
create index if not exists idx_notifikasi_profile
  on public.notifikasi(profile_id, is_read, created_at desc);
