-- ============================================================================
-- LAPOR BULUKUMBA — 03. LAPORAN, TAG OPD, TANGGAPAN, PENYELESAIAN, RIWAYAT
-- ============================================================================

create table if not exists public.laporan (
  id                uuid primary key default gen_random_uuid(),
  nomor_tiket       text unique,                       -- diisi trigger: BLK-YYYYMMDD-0001

  pelapor_id        uuid not null references public.profiles(id) on delete restrict,
  jenis_laporan_id  uuid not null references public.jenis_laporan(id) on delete restrict,
  opd_id            uuid not null references public.opd(id) on delete restrict,  -- OPD utama (snapshot; bisa dialihkan KOMINFO)

  judul             text not null,
  deskripsi         text not null,
  prioritas         prioritas_laporan not null default 'umum',
  status            status_laporan not null default 'menunggu_verifikasi',
  is_anonim         boolean not null default false,    -- sembunyikan identitas dari publik (OPD tetap lihat)

  -- LOKASI LAPORAN (wajib, dari GPS android)
  latitude          double precision not null,
  longitude         double precision not null,
  akurasi_meter     double precision,
  alamat_lokasi     text,
  desa_id           uuid references public.desa(id) on delete set null,
  kecamatan_id      uuid references public.kecamatan(id) on delete set null,

  -- VERIFIKASI KOMINFO
  approved_kominfo  boolean not null default false,
  approved_by       uuid references public.profiles(id) on delete set null,
  approved_at       timestamptz,
  alasan_penolakan  text,

  -- PENUGASAN KE PEGAWAI OPD
  petugas_id        uuid references public.profiles(id) on delete set null,
  assigned_by       uuid references public.profiles(id) on delete set null,
  assigned_at       timestamptz,

  -- PENYELESAIAN
  selesai_at        timestamptz,
  batas_sla_at      timestamptz,                       -- diisi trigger dari jenis_laporan + prioritas
  is_tepat_waktu    boolean,

  -- pengukuran kinerja (menit) — diisi trigger
  durasi_verifikasi_menit  integer,   -- created_at  → approved_at
  durasi_penugasan_menit   integer,   -- approved_at → assigned_at
  durasi_pengerjaan_menit  integer,   -- assigned_at → selesai_at
  durasi_total_menit       integer,   -- created_at  → selesai_at

  -- umpan balik masyarakat
  rating            smallint check (rating between 1 and 5),
  feedback          text,
  rated_at          timestamptz,

  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);

create index if not exists idx_laporan_pelapor    on public.laporan(pelapor_id);
create index if not exists idx_laporan_opd        on public.laporan(opd_id);
create index if not exists idx_laporan_jenis      on public.laporan(jenis_laporan_id);
create index if not exists idx_laporan_status     on public.laporan(status);
create index if not exists idx_laporan_petugas    on public.laporan(petugas_id);
create index if not exists idx_laporan_created    on public.laporan(created_at desc);
create index if not exists idx_laporan_kecamatan  on public.laporan(kecamatan_id);
create index if not exists idx_laporan_desa       on public.laporan(desa_id);
create index if not exists idx_laporan_opd_status on public.laporan(opd_id, status, approved_kominfo);
create index if not exists idx_laporan_prioritas  on public.laporan(prioritas);

-- ---------------------------------------------------------------------------
-- FOTO LAPORAN (wajib minimal 1 — divalidasi di aplikasi & RPC)
-- ---------------------------------------------------------------------------
create table if not exists public.laporan_foto (
  id           uuid primary key default gen_random_uuid(),
  laporan_id   uuid not null references public.laporan(id) on delete cascade,
  storage_path text not null,
  url          text not null,
  urutan       int not null default 0,
  created_at   timestamptz not null default now()
);
create index if not exists idx_laporan_foto_laporan on public.laporan_foto(laporan_id);

-- ---------------------------------------------------------------------------
-- TAG OPD TAMBAHAN (mis. laporan kesehatan juga men-tag RSUD)
-- ---------------------------------------------------------------------------
create table if not exists public.laporan_opd_tag (
  laporan_id   uuid not null references public.laporan(id) on delete cascade,
  opd_id       uuid not null references public.opd(id) on delete cascade,
  ditambah_oleh uuid references public.profiles(id) on delete set null,
  catatan      text,
  created_at   timestamptz not null default now(),
  primary key (laporan_id, opd_id)
);
create index if not exists idx_laporan_tag_opd on public.laporan_opd_tag(opd_id);

-- ---------------------------------------------------------------------------
-- TANGGAPAN / DISKUSI  (OPD ↔ masyarakat, dan catatan internal antar OPD)
-- ---------------------------------------------------------------------------
create table if not exists public.laporan_tanggapan (
  id          uuid primary key default gen_random_uuid(),
  laporan_id  uuid not null references public.laporan(id) on delete cascade,
  user_id     uuid not null references public.profiles(id) on delete cascade,
  opd_id      uuid references public.opd(id) on delete set null,
  isi         text not null,
  lampiran_url text,
  is_internal boolean not null default false,  -- true = tidak terlihat oleh masyarakat
  created_at  timestamptz not null default now()
);
create index if not exists idx_tanggapan_laporan on public.laporan_tanggapan(laporan_id, created_at);

-- ---------------------------------------------------------------------------
-- PENYELESAIAN oleh pegawai OPD (bisa >1 = progres; is_final menutup laporan)
-- Wajib: lat/long penyelesaian + foto penyelesaian
-- ---------------------------------------------------------------------------
create table if not exists public.penyelesaian (
  id            uuid primary key default gen_random_uuid(),
  laporan_id    uuid not null references public.laporan(id) on delete cascade,
  petugas_id    uuid not null references public.profiles(id) on delete restrict,
  opd_id        uuid not null references public.opd(id) on delete restrict,
  deskripsi     text not null,
  latitude      double precision not null,
  longitude     double precision not null,
  akurasi_meter double precision,
  alamat_lokasi text,
  biaya         numeric(16,2),
  is_final      boolean not null default false,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);
create index if not exists idx_penyelesaian_laporan on public.penyelesaian(laporan_id);
create index if not exists idx_penyelesaian_petugas on public.penyelesaian(petugas_id);
create unique index if not exists uq_penyelesaian_final
  on public.penyelesaian(laporan_id) where is_final = true;

create table if not exists public.penyelesaian_foto (
  id              uuid primary key default gen_random_uuid(),
  penyelesaian_id uuid not null references public.penyelesaian(id) on delete cascade,
  storage_path    text not null,
  url             text not null,
  urutan          int not null default 0,
  created_at      timestamptz not null default now()
);
create index if not exists idx_penyelesaian_foto on public.penyelesaian_foto(penyelesaian_id);

-- ---------------------------------------------------------------------------
-- RIWAYAT STATUS (audit trail — dasar pengukuran kinerja)
-- ---------------------------------------------------------------------------
create table if not exists public.laporan_riwayat (
  id           uuid primary key default gen_random_uuid(),
  laporan_id   uuid not null references public.laporan(id) on delete cascade,
  status_lama  status_laporan,
  status_baru  status_laporan not null,
  oleh         uuid references public.profiles(id) on delete set null,
  catatan      text,
  created_at   timestamptz not null default now()
);
create index if not exists idx_riwayat_laporan on public.laporan_riwayat(laporan_id, created_at);
