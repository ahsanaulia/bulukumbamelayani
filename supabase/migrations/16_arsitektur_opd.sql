-- ============================================================================
-- LAPOR BULUKUMBA — 16. ARSITEKTUR OPD, TIM PETUGAS, PENANGGUHAN, PRIORITAS
--
-- Perubahan:
--   1. Prioritas tidak pernah ditetapkan siapa pun — seluruh aduan bernilai
--      'penting'. Batas waktu layanan memakai sla_penting_jam dari kategori.
--   2. Alur status: diterima → diteruskan → dikerjakan → selesai,
--      dengan ditangguhkan (OPD) dan ditolak (hanya Kominfo, sebelum disposisi).
--   3. Satu aduan boleh ditangani TIM: tabel baru laporan_petugas.
--      Satu pegawai boleh memegang banyak aduan.
--   4. Penyelesaian bisa 'lapangan' (oleh petugas) atau 'kantor' (oleh admin OPD).
--   5. Penangguhan wajib disertai alasan; alasan itu dibaca warga.
--      Hitungan SLA berhenti selama aduan ditangguhkan.
--   6. Identitas pelapor terhadap petugas menjadi KONDISIONAL mengikuti
--      saklar "Sembunyikan identitas" (laporan.is_anonim).
--   7. NIK tidak lagi wajib saat akun warga dibuat (diisi setelah masuk).
--
-- Jalankan SETELAH 15_status_enum.sql. Aman dijalankan ulang.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. DEFAULT KOLOM & PRIORITAS TUNGGAL
-- ---------------------------------------------------------------------------
alter table public.laporan alter column status    set default 'diterima';
alter table public.laporan alter column prioritas set default 'penting';

-- Seluruh aduan disamakan: prioritas tidak lagi menjadi pembeda.
update public.laporan set prioritas = 'penting' where prioritas <> 'penting';

comment on column public.laporan.prioritas is
  'Tidak dipakai lagi sebagai pembeda. Seluruh aduan bernilai penting; '
  'batas waktu diambil dari kategori_laporan.sla_penting_jam.';

-- ---------------------------------------------------------------------------
-- 2. KOLOM BARU: PENANGGUHAN & CARA PENYELESAIAN
-- ---------------------------------------------------------------------------
alter table public.laporan
  add column if not exists alasan_penangguhan       text,
  add column if not exists ditangguhkan_at          timestamptz,
  add column if not exists ditangguhkan_oleh        uuid references public.profiles(id),
  add column if not exists ditangguhkan_total_menit integer not null default 0,
  add column if not exists cara_penyelesaian        text;

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'chk_cara_penyelesaian') then
    alter table public.laporan
      add constraint chk_cara_penyelesaian
      check (cara_penyelesaian is null or cara_penyelesaian in ('lapangan','kantor'));
  end if;
end$$;

alter table public.penyelesaian
  add column if not exists jenis text not null default 'lapangan';

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'chk_penyelesaian_jenis') then
    alter table public.penyelesaian
      add constraint chk_penyelesaian_jenis check (jenis in ('lapangan','kantor'));
  end if;
end$$;

comment on column public.laporan.cara_penyelesaian is
  'lapangan = dikerjakan petugas; kantor = diselesaikan admin OPD tanpa turun lapangan.';

-- ---------------------------------------------------------------------------
-- 3. NIK TIDAK LAGI WAJIB SAAT AKUN DIBUAT
--    (warga mendaftar lewat Google / email, NIK dilengkapi setelah masuk)
-- ---------------------------------------------------------------------------
alter table public.profiles drop constraint if exists chk_masyarakat_nik;

-- ---------------------------------------------------------------------------
-- 4. TABEL TIM PETUGAS
-- ---------------------------------------------------------------------------
create table if not exists public.laporan_petugas (
  id              uuid primary key default gen_random_uuid(),
  laporan_id      uuid not null references public.laporan(id) on delete cascade,
  petugas_id      uuid not null references public.profiles(id) on delete restrict,
  peran           text not null default 'anggota' check (peran in ('ketua','anggota')),
  ditugaskan_oleh uuid references public.profiles(id) on delete set null,
  ditugaskan_at   timestamptz not null default now(),
  diterima_at     timestamptz,
  created_at      timestamptz not null default now(),
  unique (laporan_id, petugas_id)
);

create index if not exists idx_laporan_petugas_petugas
  on public.laporan_petugas(petugas_id, ditugaskan_at desc);
create index if not exists idx_laporan_petugas_laporan
  on public.laporan_petugas(laporan_id);

comment on table public.laporan_petugas is
  'Penugasan banyak pegawai pada satu aduan. laporan.petugas_id tetap diisi '
  'ketua tim agar tampilan ringkas dan skor pegawai tidak perlu dirombak.';

alter table public.laporan_petugas enable row level security;
grant select, insert, update, delete on public.laporan_petugas to authenticated;

-- ---------------------------------------------------------------------------
-- 5. HELPER DIPERBARUI
-- ---------------------------------------------------------------------------

-- Petugas = ketua tim lama (laporan.petugas_id) ATAU anggota tim baru.
create or replace function public.saya_petugas(p_laporan_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.laporan l
    where l.id = p_laporan_id and l.petugas_id = auth.uid()
  ) or exists (
    select 1 from public.laporan_petugas lp
    where lp.laporan_id = p_laporan_id and lp.petugas_id = auth.uid()
  );
$$;

-- Pelapor boleh menyunting selama aduan belum didisposisikan.
create or replace function public.saya_pelapor_belum_verifikasi(p_laporan_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.laporan l
                 where l.id = p_laporan_id
                   and l.pelapor_id = auth.uid()
                   and l.opd_id is null
                   and l.status = 'diterima');
$$;

-- IDENTITAS PELAPOR
--   admin OPD  : selalu boleh (termasuk aduan anonim, agar aduan palsu bisa ditindak)
--   petugas    : hanya pada aduan yang ditugaskan kepadanya DAN tidak anonim
--   lainnya    : tidak
create or replace function public.pelapor_di_opd_saya(p_profile_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select
    (public.is_admin_opd() and exists (
       select 1 from public.laporan l
       where l.pelapor_id = p_profile_id
         and (l.opd_id = public.auth_opd_id() or public.opd_ditag(l.id))
    ))
    or
    (public.auth_role() = 'pegawai_opd' and exists (
       select 1 from public.laporan l
       where l.pelapor_id = p_profile_id
         and l.is_anonim = false
         and (l.petugas_id = auth.uid()
              or exists (select 1 from public.laporan_petugas lp
                         where lp.laporan_id = l.id and lp.petugas_id = auth.uid()))
    ));
$$;

comment on function public.pelapor_di_opd_saya(uuid) is
  'Admin OPD selalu melihat identitas pelapor. Petugas hanya pada aduan yang '
  'ditugaskan kepadanya dan hanya bila warga tidak mengaktifkan "Sembunyikan identitas".';

-- ---------------------------------------------------------------------------
-- 6. TRIGGER INSERT — SLA selalu dari sla_penting_jam
-- ---------------------------------------------------------------------------
create or replace function public.laporan_before_insert()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_jam int;
begin
  new.prioritas := 'penting';

  if new.kategori_id is not null then
    select sla_penting_jam into v_jam
      from public.kategori_laporan where id = new.kategori_id;
  elsif new.jenis_laporan_id is not null then
    select sla_penting_jam into v_jam
      from public.jenis_laporan where id = new.jenis_laporan_id;
  end if;

  if new.nomor_tiket is null then
    for i in 1..5 loop
      new.nomor_tiket := public.generate_nomor_tiket();
      exit when not exists (select 1 from public.laporan where nomor_tiket = new.nomor_tiket);
      new.nomor_tiket := new.nomor_tiket || '-' || i::text;
    end loop;
  end if;

  new.batas_sla_at := coalesce(new.created_at, now())
                      + make_interval(hours => coalesce(v_jam, 72));

  -- SATU PINTU: aduan menunggu disposisi Dinas Kominfo.
  new.opd_id            := null;
  new.petugas_id        := null;
  new.cara_penyelesaian := null;
  new.status            := 'diterima';
  new.approved_kominfo  := false;
  return new;
end$$;

drop trigger if exists trg_laporan_before_insert on public.laporan;
create trigger trg_laporan_before_insert before insert on public.laporan
for each row execute function public.laporan_before_insert();

-- ---------------------------------------------------------------------------
-- 7. TRIGGER UPDATE — disposisi, jeda SLA saat ditangguhkan, durasi kinerja
-- ---------------------------------------------------------------------------
create or replace function public.laporan_before_update()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_jeda int;
begin
  -- disposisi pertama kali
  if old.opd_id is null and new.opd_id is not null then
    new.didisposisi_at   := coalesce(new.didisposisi_at, now());
    new.didisposisi_oleh := coalesce(new.didisposisi_oleh, auth.uid());
    if new.status = 'diterima' then
      new.status := 'diteruskan';
    end if;
  end if;

  -- mulai ditangguhkan → catat waktunya
  if new.status = 'ditangguhkan' and old.status <> 'ditangguhkan' then
    new.ditangguhkan_at   := coalesce(new.ditangguhkan_at, now());
    new.ditangguhkan_oleh := coalesce(new.ditangguhkan_oleh, auth.uid());
  end if;

  -- keluar dari penangguhan → batas waktu digeser sepanjang masa tangguh
  if old.status = 'ditangguhkan' and new.status <> 'ditangguhkan'
     and old.ditangguhkan_at is not null then
    v_jeda := greatest(0, (extract(epoch from (now() - old.ditangguhkan_at)) / 60)::int);
    new.ditangguhkan_total_menit := coalesce(old.ditangguhkan_total_menit, 0) + v_jeda;
    if new.batas_sla_at is not null then
      new.batas_sla_at := new.batas_sla_at + make_interval(mins => v_jeda);
    end if;
    new.ditangguhkan_at := null;
  end if;

  if new.approved_at is not null then
    new.durasi_verifikasi_menit :=
      (extract(epoch from (new.approved_at - new.created_at)) / 60)::int;
  end if;
  if new.assigned_at is not null then
    new.durasi_penugasan_menit :=
      (extract(epoch from (new.assigned_at - new.created_at)) / 60)::int;
  end if;
  if new.selesai_at is not null then
    new.durasi_total_menit :=
      (extract(epoch from (new.selesai_at - new.created_at)) / 60)::int
      - coalesce(new.ditangguhkan_total_menit, 0);
    if new.assigned_at is not null then
      new.durasi_pengerjaan_menit :=
        (extract(epoch from (new.selesai_at - new.assigned_at)) / 60)::int
        - coalesce(new.ditangguhkan_total_menit, 0);
    end if;
    if new.batas_sla_at is not null then
      new.is_tepat_waktu := new.selesai_at <= new.batas_sla_at;
    end if;
  end if;
  return new;
end$$;

drop trigger if exists trg_laporan_before_update on public.laporan;
create trigger trg_laporan_before_update before update on public.laporan
for each row execute function public.laporan_before_update();

-- ---------------------------------------------------------------------------
-- 8. NOTIFIKASI — label status baru, tanpa penanda darurat
-- ---------------------------------------------------------------------------
create or replace function public.laporan_after_insert()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_isi text; v_kategori text;
begin
  select nama into v_kategori from public.kategori_laporan where id = new.kategori_id;
  v_isi := new.nomor_tiket || ' — ' || coalesce(v_kategori, 'Aduan') || ' · ' || new.judul;

  insert into public.laporan_riwayat(laporan_id, status_lama, status_baru, oleh, catatan)
  values (new.id, null, new.status, new.pelapor_id,
          'Aduan masuk, menunggu disposisi Dinas Kominfo');

  insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
  select p.id, 'Aduan baru masuk', v_isi, 'laporan', new.id, 'laporan'
  from public.profiles p
  where p.role = 'admin_utama' and p.is_active;

  return new;
end$$;

drop trigger if exists trg_laporan_after_insert on public.laporan;
create trigger trg_laporan_after_insert after insert on public.laporan
for each row execute function public.laporan_after_insert();

create or replace function public.laporan_after_update()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_judul text; v_isi text;
begin
  v_isi := new.nomor_tiket || ' — ' || new.judul;

  if old.opd_id is distinct from new.opd_id and new.opd_id is not null then
    insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
    select p.id, 'Aduan didisposisikan ke OPD Anda', v_isi, 'laporan', new.id, 'laporan'
    from public.profiles p
    where p.is_active and p.role in ('admin_opd','pegawai_opd') and p.opd_id = new.opd_id;
  end if;

  if new.status is distinct from old.status then
    insert into public.laporan_riwayat(laporan_id, status_lama, status_baru, oleh, catatan)
    values (new.id, old.status, new.status, auth.uid(),
            coalesce(new.alasan_penolakan, new.alasan_penangguhan));

    v_judul := case new.status
      when 'diteruskan'   then 'Aduan Anda diteruskan ke instansi terkait'
      when 'dikerjakan'   then 'Aduan Anda sedang dikerjakan'
      when 'ditangguhkan' then 'Aduan Anda ditangguhkan sementara'
      when 'ditolak'      then 'Aduan Anda ditolak'
      when 'selesai'      then 'Aduan Anda telah diselesaikan'
      else 'Status aduan diperbarui' end;

    insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
    values (new.pelapor_id,
            v_judul,
            case when new.status = 'ditangguhkan' and new.alasan_penangguhan is not null
                 then v_isi || ' · ' || new.alasan_penangguhan
                 when new.status = 'ditolak' and new.alasan_penolakan is not null
                 then v_isi || ' · ' || new.alasan_penolakan
                 else v_isi end,
            'laporan', new.id, 'laporan');
  end if;

  if new.approved_kominfo and not old.approved_kominfo then
    insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
    values (new.pelapor_id, 'Aduan Anda terverifikasi Dinas Kominfo',
            v_isi, 'laporan', new.id, 'laporan');
  end if;

  return new;
end$$;

drop trigger if exists trg_laporan_after_update on public.laporan;
create trigger trg_laporan_after_update after update on public.laporan
for each row execute function public.laporan_after_update();

-- Notifikasi penugasan kini dari tabel tim, bukan dari kolom petugas_id.
create or replace function public.laporan_petugas_after_insert()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_isi text;
begin
  select nomor_tiket || ' — ' || judul into v_isi
    from public.laporan where id = new.laporan_id;

  insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
  values (new.petugas_id,
          case when new.peran = 'ketua'
               then 'Anda ditugaskan sebagai ketua penanganan aduan'
               else 'Anda ditugaskan menangani aduan' end,
          v_isi, 'laporan', new.laporan_id, 'laporan');
  return new;
end$$;

drop trigger if exists trg_laporan_petugas_after_insert on public.laporan_petugas;
create trigger trg_laporan_petugas_after_insert after insert on public.laporan_petugas
for each row execute function public.laporan_petugas_after_insert();

-- ---------------------------------------------------------------------------
-- 9. PENYELESAIAN FINAL → tutup aduan
-- ---------------------------------------------------------------------------
create or replace function public.penyelesaian_after_insert()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.is_final then
    update public.laporan
       set status     = 'selesai',
           selesai_at = coalesce(selesai_at, new.created_at),
           petugas_id = coalesce(petugas_id, new.petugas_id)
     where id = new.laporan_id;
  else
    update public.laporan
       set status = case when status in ('diteruskan','ditangguhkan')
                         then 'dikerjakan'::status_laporan else status end
     where id = new.laporan_id;
  end if;
  return new;
end$$;

drop trigger if exists trg_penyelesaian_after_insert on public.penyelesaian;
create trigger trg_penyelesaian_after_insert after insert on public.penyelesaian
for each row execute function public.penyelesaian_after_insert();

-- ---------------------------------------------------------------------------
-- 10. RPC TINDAKAN ADMIN OPD
-- ---------------------------------------------------------------------------

-- Tugaskan satu atau beberapa pegawai. Elemen pertama menjadi ketua tim.
create or replace function public.tugaskan_petugas(
  p_laporan_id  uuid,
  p_petugas_ids uuid[]
) returns void language plpgsql security definer set search_path = public as $$
declare v_opd uuid; v_ketua uuid; v_id uuid; i int := 0;
begin
  if not public.is_admin_opd() then
    raise exception 'Hanya admin OPD yang dapat menugaskan pegawai';
  end if;
  if p_petugas_ids is null or array_length(p_petugas_ids, 1) is null then
    raise exception 'Pilih minimal satu pegawai';
  end if;

  select opd_id into v_opd from public.laporan where id = p_laporan_id;
  if v_opd is null or v_opd <> public.auth_opd_id() then
    raise exception 'Aduan ini bukan urusan OPD Anda';
  end if;

  if exists (
    select 1 from unnest(p_petugas_ids) x(id)
    left join public.profiles p on p.id = x.id
    where p.id is null or p.opd_id <> v_opd
       or p.role not in ('pegawai_opd','admin_opd') or not p.is_active
  ) then
    raise exception 'Ada pegawai yang tidak terdaftar aktif pada OPD Anda';
  end if;

  v_ketua := p_petugas_ids[1];

  delete from public.laporan_petugas
   where laporan_id = p_laporan_id and petugas_id <> all (p_petugas_ids);

  foreach v_id in array p_petugas_ids loop
    i := i + 1;
    insert into public.laporan_petugas(laporan_id, petugas_id, peran, ditugaskan_oleh)
    values (p_laporan_id, v_id,
            case when i = 1 then 'ketua' else 'anggota' end, auth.uid())
    on conflict (laporan_id, petugas_id)
      do update set peran = excluded.peran;
  end loop;

  update public.laporan
     set petugas_id        = v_ketua,
         assigned_by       = auth.uid(),
         assigned_at       = coalesce(assigned_at, now()),
         cara_penyelesaian = 'lapangan',
         alasan_penangguhan = null,
         status            = case when status in ('diteruskan','ditangguhkan')
                                  then 'dikerjakan'::status_laporan else status end
   where id = p_laporan_id;
end$$;
grant execute on function public.tugaskan_petugas(uuid, uuid[]) to authenticated;

-- Aduan diselesaikan di kantor, tanpa petugas lapangan.
create or replace function public.penyelesaian_di_kantor(p_laporan_id uuid)
returns void language plpgsql security definer set search_path = public as $$
declare v_opd uuid;
begin
  if not public.is_admin_opd() then
    raise exception 'Hanya admin OPD yang dapat menetapkan penyelesaian di kantor';
  end if;
  select opd_id into v_opd from public.laporan where id = p_laporan_id;
  if v_opd is null or v_opd <> public.auth_opd_id() then
    raise exception 'Aduan ini bukan urusan OPD Anda';
  end if;

  delete from public.laporan_petugas where laporan_id = p_laporan_id;

  update public.laporan
     set petugas_id        = null,
         assigned_by       = auth.uid(),
         assigned_at       = coalesce(assigned_at, now()),
         cara_penyelesaian = 'kantor',
         alasan_penangguhan = null,
         status            = case when status in ('diteruskan','ditangguhkan')
                                  then 'dikerjakan'::status_laporan else status end
   where id = p_laporan_id;
end$$;
grant execute on function public.penyelesaian_di_kantor(uuid) to authenticated;

-- Tangguhkan dengan alasan (alasan dibaca warga).
create or replace function public.tangguhkan_laporan(
  p_laporan_id uuid,
  p_alasan     text
) returns void language plpgsql security definer set search_path = public as $$
declare v_opd uuid; v_status status_laporan;
begin
  if not public.is_admin_opd() then
    raise exception 'Hanya admin OPD yang dapat menangguhkan aduan';
  end if;
  if p_alasan is null or length(trim(p_alasan)) < 5 then
    raise exception 'Alasan penangguhan wajib diisi';
  end if;

  select opd_id, status into v_opd, v_status
    from public.laporan where id = p_laporan_id;
  if v_opd is null or v_opd <> public.auth_opd_id() then
    raise exception 'Aduan ini bukan urusan OPD Anda';
  end if;
  if v_status = 'selesai' then
    raise exception 'Aduan yang sudah selesai tidak dapat ditangguhkan';
  end if;

  update public.laporan
     set status             = 'ditangguhkan',
         alasan_penangguhan = trim(p_alasan),
         ditangguhkan_at    = now(),
         ditangguhkan_oleh  = auth.uid()
   where id = p_laporan_id;
end$$;
grant execute on function public.tangguhkan_laporan(uuid, text) to authenticated;

-- Buka kembali aduan yang ditangguhkan.
create or replace function public.buka_penangguhan(p_laporan_id uuid)
returns void language plpgsql security definer set search_path = public as $$
declare v_opd uuid; v_cara text; v_ada_petugas boolean;
begin
  if not public.is_admin_opd() then
    raise exception 'Hanya admin OPD yang dapat membuka penangguhan';
  end if;
  select opd_id, cara_penyelesaian into v_opd, v_cara
    from public.laporan where id = p_laporan_id;
  if v_opd is null or v_opd <> public.auth_opd_id() then
    raise exception 'Aduan ini bukan urusan OPD Anda';
  end if;

  select exists (select 1 from public.laporan_petugas where laporan_id = p_laporan_id)
    into v_ada_petugas;

  update public.laporan
     set status = case when v_ada_petugas or v_cara = 'kantor'
                       then 'dikerjakan'::status_laporan
                       else 'diteruskan'::status_laporan end,
         alasan_penangguhan = null
   where id = p_laporan_id and status = 'ditangguhkan';
end$$;
grant execute on function public.buka_penangguhan(uuid) to authenticated;

-- Penolakan: hanya admin utama, hanya sebelum aduan didisposisikan.
create or replace function public.tolak_laporan(
  p_laporan_id uuid,
  p_alasan     text
) returns void language plpgsql security definer set search_path = public as $$
declare v_opd uuid;
begin
  if not public.is_admin_utama() then
    raise exception 'Hanya admin utama Dinas Kominfo yang dapat menolak aduan';
  end if;
  if p_alasan is null or length(trim(p_alasan)) < 5 then
    raise exception 'Alasan penolakan wajib diisi';
  end if;

  select opd_id into v_opd from public.laporan where id = p_laporan_id;
  if v_opd is not null then
    raise exception 'Aduan yang sudah diteruskan ke OPD tidak dapat ditolak';
  end if;

  update public.laporan
     set status = 'ditolak',
         alasan_penolakan = trim(p_alasan),
         approved_by = auth.uid(),
         approved_at = coalesce(approved_at, now())
   where id = p_laporan_id and opd_id is null;
end$$;
grant execute on function public.tolak_laporan(uuid, text) to authenticated;

-- Disposisi menyesuaikan nama status baru.
create or replace function public.disposisi_laporan(
  p_laporan_id uuid,
  p_opd_id     uuid,
  p_catatan    text default null
) returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin_utama() then
    raise exception 'Hanya admin utama Dinas Kominfo yang dapat mendisposisikan aduan';
  end if;
  if not exists (select 1 from public.opd where id = p_opd_id and is_active) then
    raise exception 'OPD tujuan tidak ditemukan atau tidak aktif';
  end if;

  update public.laporan
     set opd_id           = p_opd_id,
         didisposisi_at   = now(),
         didisposisi_oleh = auth.uid(),
         status           = case when status = 'diterima'
                                 then 'diteruskan'::status_laporan else status end,
         approved_kominfo = true,
         approved_by      = coalesce(approved_by, auth.uid()),
         approved_at      = coalesce(approved_at, now())
   where id = p_laporan_id;

  if p_catatan is not null and length(trim(p_catatan)) > 0 then
    insert into public.laporan_tanggapan(laporan_id, user_id, opd_id, isi, is_internal)
    values (p_laporan_id, auth.uid(), p_opd_id, p_catatan, true);
  end if;
end$$;
grant execute on function public.disposisi_laporan(uuid, uuid, text) to authenticated;

-- Petugas menerima tugas → mencatat waktu terima pada barisnya sendiri.
create or replace function public.terima_tugas(p_laporan_id uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  update public.laporan_petugas
     set diterima_at = coalesce(diterima_at, now())
   where laporan_id = p_laporan_id and petugas_id = auth.uid();
  if not found then
    raise exception 'Anda tidak ditugaskan pada aduan ini';
  end if;
end$$;
grant execute on function public.terima_tugas(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 11. POLICY
-- ---------------------------------------------------------------------------
drop policy if exists laporan_update_pelapor on public.laporan;
create policy laporan_update_pelapor on public.laporan
  for update to authenticated
  using (pelapor_id = auth.uid() and opd_id is null and status = 'diterima')
  with check (pelapor_id = auth.uid());

drop policy if exists laporan_update_pegawai on public.laporan;
create policy laporan_update_pegawai on public.laporan
  for update to authenticated
  using (public.saya_petugas(laporan.id))
  with check (public.saya_petugas(laporan.id));

drop policy if exists lp_select on public.laporan_petugas;
create policy lp_select on public.laporan_petugas
  for select to authenticated
  using (petugas_id = auth.uid() or public.bisa_lihat_laporan(laporan_id));

drop policy if exists lp_write_admin on public.laporan_petugas;
create policy lp_write_admin on public.laporan_petugas
  for all to authenticated
  using (public.is_admin_utama()
         or (public.is_admin_opd() and public.laporan_milik_opd(laporan_id)))
  with check (public.is_admin_utama()
         or (public.is_admin_opd() and public.laporan_milik_opd(laporan_id)));

drop policy if exists lp_update_diri on public.laporan_petugas;
create policy lp_update_diri on public.laporan_petugas
  for update to authenticated
  using (petugas_id = auth.uid()) with check (petugas_id = auth.uid());

-- ---------------------------------------------------------------------------
-- 12. VIEW
-- ---------------------------------------------------------------------------
drop view if exists public.v_laporan_detail cascade;
create view public.v_laporan_detail
with (security_invoker = true) as
select
  l.*,
  jl.nama            as jenis_nama,
  jl.icon_url        as jenis_icon,
  kl.nama            as kategori_nama,
  kl.ikon            as kategori_ikon,
  kl.warna           as kategori_warna,
  o.nama             as opd_nama,
  o.singkatan        as opd_singkatan,
  pel.nama_lengkap   as pelapor_nama,
  pel.nik            as pelapor_nik,
  pel.avatar_url     as pelapor_avatar,
  pel.no_hp          as pelapor_hp,
  pel.alamat         as pelapor_alamat,
  pet.nama_lengkap   as petugas_nama,
  k.nama             as kecamatan_nama,
  d.nama             as desa_nama,
  (select count(*) from public.laporan_foto f where f.laporan_id = l.id)         as jumlah_foto,
  (select count(*) from public.laporan_tanggapan tg where tg.laporan_id = l.id)  as jumlah_tanggapan,
  (select count(*) from public.laporan_petugas lp where lp.laporan_id = l.id)    as jumlah_petugas,
  (select array_agg(t.opd_id) from public.laporan_opd_tag t where t.laporan_id = l.id) as opd_tag_ids
from public.laporan l
left join public.jenis_laporan jl    on jl.id = l.jenis_laporan_id
left join public.kategori_laporan kl on kl.id = l.kategori_id
left join public.opd o               on o.id  = l.opd_id
left join public.profiles pel        on pel.id = l.pelapor_id
left join public.profiles pet        on pet.id = l.petugas_id
left join public.kecamatan k         on k.id = l.kecamatan_id
left join public.desa d              on d.id = l.desa_id;

grant select on public.v_laporan_detail to authenticated;

drop view if exists public.v_statistik_opd cascade;
create view public.v_statistik_opd
with (security_invoker = true) as
select
  o.id as opd_id, o.nama as opd_nama, o.singkatan,
  count(l.id)                                            as total_laporan,
  count(*) filter (where l.status = 'diteruskan')        as aduan_baru,
  count(*) filter (where l.status = 'dikerjakan')        as dikerjakan,
  count(*) filter (where l.status = 'ditangguhkan')      as ditangguhkan,
  count(*) filter (where l.status = 'selesai')           as selesai,
  count(*) filter (where l.status = 'ditolak')           as ditolak,
  count(*) filter (where l.is_tepat_waktu is true)       as tepat_waktu,
  count(*) filter (where l.is_tepat_waktu is false)      as terlambat,
  round(avg(l.durasi_total_menit) filter (where l.status='selesai')/60.0, 2) as rata_jam_penyelesaian,
  round(avg(l.rating) filter (where l.rating is not null), 2) as rata_rating
from public.opd o
left join public.laporan l on l.opd_id = o.id
group by o.id, o.nama, o.singkatan;

grant select on public.v_statistik_opd to authenticated;

drop view if exists public.v_kinerja_petugas cascade;
create view public.v_kinerja_petugas
with (security_invoker = true) as
select
  p.id as petugas_id, p.nama_lengkap, p.opd_id, o.nama as opd_nama,
  count(l.id)                                            as total_ditangani,
  count(*) filter (where l.status = 'selesai')           as selesai,
  count(*) filter (where l.is_tepat_waktu is true)       as tepat_waktu,
  round(avg(l.durasi_pengerjaan_menit) filter (where l.status='selesai')/60.0, 2) as rata_jam_kerja,
  round(avg(l.rating) filter (where l.rating is not null), 2) as rata_rating
from public.profiles p
join public.opd o on o.id = p.opd_id
left join public.laporan_petugas lp on lp.petugas_id = p.id
left join public.laporan l on l.id = lp.laporan_id
where p.role = 'pegawai_opd'
group by p.id, p.nama_lengkap, p.opd_id, o.nama;

grant select on public.v_kinerja_petugas to authenticated;

-- ---------------------------------------------------------------------------
-- 13. REALTIME
-- ---------------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['laporan_petugas'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end$$;

-- ---------------------------------------------------------------------------
-- 14. PINDAHKAN PENUGASAN LAMA KE TABEL TIM
-- ---------------------------------------------------------------------------
insert into public.laporan_petugas(laporan_id, petugas_id, peran, ditugaskan_oleh, ditugaskan_at)
select l.id, l.petugas_id, 'ketua', l.assigned_by, coalesce(l.assigned_at, l.created_at)
from public.laporan l
where l.petugas_id is not null
on conflict (laporan_id, petugas_id) do nothing;

update public.laporan
   set cara_penyelesaian = 'lapangan'
 where petugas_id is not null and cara_penyelesaian is null;

notify pgrst, 'reload schema';

select 'Migrasi 16 selesai. Sekarang jalankan 17_chat.sql.' as pesan;
