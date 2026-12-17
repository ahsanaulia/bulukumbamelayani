-- ============================================================================
-- LAPOR BULUKUMBA — 17. CHAT DUA SALURAN
--
--   warga_kominfo : warga  ↔ admin utama Dinas Kominfo
--   kominfo_opd   : Kominfo ↔ admin OPD (utas milik OPD, bukan milik orang)
--
-- Admin OPD tidak dapat menghubungi warga, dan warga tidak dapat menghubungi
-- OPD. Kominfo tetap menjadi satu-satunya pintu.
--
-- Jalankan SETELAH 15 dan 16. Aman dijalankan ulang.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. TABEL
-- ---------------------------------------------------------------------------
create table if not exists public.percakapan (
  id                   uuid primary key default gen_random_uuid(),
  jenis                jenis_percakapan not null,
  warga_id             uuid references public.profiles(id) on delete cascade,
  opd_id               uuid references public.opd(id) on delete cascade,
  pesan_terakhir       text,
  pesan_terakhir_at    timestamptz,
  belum_dibaca_lawan   integer not null default 0,   -- milik warga / OPD
  belum_dibaca_kominfo integer not null default 0,
  status               text not null default 'terbuka' check (status in ('terbuka','selesai')),
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),
  constraint chk_percakapan_pihak check (
    (jenis = 'warga_kominfo' and warga_id is not null and opd_id is null) or
    (jenis = 'kominfo_opd'   and opd_id   is not null and warga_id is null)
  )
);

create unique index if not exists uq_percakapan_warga
  on public.percakapan (warga_id) where jenis = 'warga_kominfo';
create unique index if not exists uq_percakapan_opd
  on public.percakapan (opd_id) where jenis = 'kominfo_opd';
create index if not exists idx_percakapan_terakhir
  on public.percakapan (pesan_terakhir_at desc nulls last);

create table if not exists public.pesan (
  id            uuid primary key default gen_random_uuid(),
  percakapan_id uuid not null references public.percakapan(id) on delete cascade,
  pengirim_id   uuid not null references public.profiles(id) on delete cascade,
  sisi          text not null check (sisi in ('warga','kominfo','opd')),
  isi           text not null,
  created_at    timestamptz not null default now()
);

create index if not exists idx_pesan_percakapan
  on public.pesan (percakapan_id, created_at);

comment on column public.pesan.sisi is
  'Disimpan agar gelembung pesan dapat ditempatkan kiri/kanan tanpa join ke '
  'profiles — stream() realtime Supabase tidak dapat melakukan join.';

drop trigger if exists trg_percakapan_updated on public.percakapan;
create trigger trg_percakapan_updated before update on public.percakapan
for each row execute function public.set_updated_at();

alter table public.percakapan enable row level security;
alter table public.pesan      enable row level security;
grant select, insert, update on public.percakapan to authenticated;
grant select, insert on public.pesan to authenticated;

-- ---------------------------------------------------------------------------
-- 2. HELPER AKSES
-- ---------------------------------------------------------------------------
create or replace function public.bisa_lihat_percakapan(p_percakapan_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.percakapan c
    where c.id = p_percakapan_id
      and (
        public.is_admin_utama()
        or (c.jenis = 'warga_kominfo' and c.warga_id = auth.uid())
        or (c.jenis = 'kominfo_opd'   and public.is_admin_opd()
            and c.opd_id = public.auth_opd_id())
      )
  );
$$;

-- ---------------------------------------------------------------------------
-- 3. POLICY
-- ---------------------------------------------------------------------------
drop policy if exists percakapan_select on public.percakapan;
create policy percakapan_select on public.percakapan
  for select to authenticated
  using (
    public.is_admin_utama()
    or (jenis = 'warga_kominfo' and warga_id = auth.uid())
    or (jenis = 'kominfo_opd' and public.is_admin_opd() and opd_id = public.auth_opd_id())
  );

drop policy if exists percakapan_insert on public.percakapan;
create policy percakapan_insert on public.percakapan
  for insert to authenticated
  with check (
    public.is_admin_utama()
    or (jenis = 'warga_kominfo' and warga_id = auth.uid()
        and public.auth_role() = 'masyarakat')
    or (jenis = 'kominfo_opd' and public.is_admin_opd() and opd_id = public.auth_opd_id())
  );

drop policy if exists percakapan_update on public.percakapan;
create policy percakapan_update on public.percakapan
  for update to authenticated
  using (
    public.is_admin_utama()
    or (jenis = 'warga_kominfo' and warga_id = auth.uid())
    or (jenis = 'kominfo_opd' and public.is_admin_opd() and opd_id = public.auth_opd_id())
  )
  with check (true);

drop policy if exists pesan_select on public.pesan;
create policy pesan_select on public.pesan
  for select to authenticated
  using (public.bisa_lihat_percakapan(percakapan_id));

drop policy if exists pesan_insert on public.pesan;
create policy pesan_insert on public.pesan
  for insert to authenticated
  with check (pengirim_id = auth.uid() and public.bisa_lihat_percakapan(percakapan_id));

-- ---------------------------------------------------------------------------
-- 4. PEMICU: ringkasan utas, penghitung belum dibaca, notifikasi
-- ---------------------------------------------------------------------------
create or replace function public.pesan_after_insert()
returns trigger language plpgsql security definer set search_path = public as $$
declare c public.percakapan; v_nama text;
begin
  select * into c from public.percakapan where id = new.percakapan_id;

  update public.percakapan
     set pesan_terakhir    = left(new.isi, 160),
         pesan_terakhir_at = new.created_at,
         belum_dibaca_lawan = case when new.sisi = 'kominfo'
                                   then belum_dibaca_lawan + 1 else belum_dibaca_lawan end,
         belum_dibaca_kominfo = case when new.sisi <> 'kominfo'
                                   then belum_dibaca_kominfo + 1 else belum_dibaca_kominfo end
   where id = new.percakapan_id;

  select nama_lengkap into v_nama from public.profiles where id = new.pengirim_id;

  if new.sisi = 'kominfo' then
    -- balasan Kominfo → ke warga, atau ke seluruh admin OPD tujuan
    if c.jenis = 'warga_kominfo' then
      insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
      values (c.warga_id, 'Balasan dari admin', left(new.isi, 160),
              'pesan', c.id, 'percakapan');
    else
      insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
      select p.id, 'Pesan dari Dinas Kominfo', left(new.isi, 160),
             'pesan', c.id, 'percakapan'
      from public.profiles p
      where p.is_active and p.role = 'admin_opd' and p.opd_id = c.opd_id;
    end if;
  else
    -- pesan masuk → seluruh admin utama Kominfo
    insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
    select p.id,
           case when c.jenis = 'warga_kominfo'
                then 'Pesan baru dari warga' || coalesce(' · ' || v_nama, '')
                else 'Pesan baru dari OPD' end,
           left(new.isi, 160), 'pesan', c.id, 'percakapan'
    from public.profiles p
    where p.is_active and p.role = 'admin_utama';
  end if;

  return new;
end$$;

drop trigger if exists trg_pesan_after_insert on public.pesan;
create trigger trg_pesan_after_insert after insert on public.pesan
for each row execute function public.pesan_after_insert();

-- ---------------------------------------------------------------------------
-- 5. RPC
-- ---------------------------------------------------------------------------

-- Utas milik pengguna yang sedang masuk; dibuat bila belum ada.
create or replace function public.percakapan_saya()
returns uuid language plpgsql security definer set search_path = public as $$
declare v_role app_role; v_opd uuid; v_id uuid;
begin
  v_role := public.auth_role();

  if v_role = 'masyarakat' then
    select id into v_id from public.percakapan
     where jenis = 'warga_kominfo' and warga_id = auth.uid();
    if v_id is null then
      insert into public.percakapan(jenis, warga_id)
      values ('warga_kominfo', auth.uid()) returning id into v_id;
    end if;
    return v_id;
  end if;

  if v_role = 'admin_opd' then
    v_opd := public.auth_opd_id();
    select id into v_id from public.percakapan
     where jenis = 'kominfo_opd' and opd_id = v_opd;
    if v_id is null then
      insert into public.percakapan(jenis, opd_id)
      values ('kominfo_opd', v_opd) returning id into v_id;
    end if;
    return v_id;
  end if;

  raise exception 'Peran ini tidak memiliki utas percakapan sendiri';
end$$;
grant execute on function public.percakapan_saya() to authenticated;

-- Utas Kominfo ke sebuah OPD; dibuat bila belum ada.
create or replace function public.percakapan_opd(p_opd_id uuid)
returns uuid language plpgsql security definer set search_path = public as $$
declare v_id uuid;
begin
  if not public.is_admin_utama() then
    raise exception 'Hanya admin utama Dinas Kominfo yang dapat membuka utas OPD';
  end if;
  select id into v_id from public.percakapan
   where jenis = 'kominfo_opd' and opd_id = p_opd_id;
  if v_id is null then
    insert into public.percakapan(jenis, opd_id)
    values ('kominfo_opd', p_opd_id) returning id into v_id;
  end if;
  return v_id;
end$$;
grant execute on function public.percakapan_opd(uuid) to authenticated;

-- Kirim pesan; sisi ditentukan server dari peran pengirim.
create or replace function public.kirim_pesan(
  p_percakapan_id uuid,
  p_isi           text
) returns uuid language plpgsql security definer set search_path = public as $$
declare v_role app_role; v_sisi text; v_id uuid;
begin
  if p_isi is null or length(trim(p_isi)) = 0 then
    raise exception 'Pesan tidak boleh kosong';
  end if;
  if not public.bisa_lihat_percakapan(p_percakapan_id) then
    raise exception 'Anda tidak memiliki akses ke percakapan ini';
  end if;

  v_role := public.auth_role();
  v_sisi := case v_role
              when 'masyarakat'  then 'warga'
              when 'admin_utama' then 'kominfo'
              when 'admin_opd'   then 'opd'
              else null end;
  if v_sisi is null then
    raise exception 'Peran ini tidak dapat mengirim pesan';
  end if;

  insert into public.pesan(percakapan_id, pengirim_id, sisi, isi)
  values (p_percakapan_id, auth.uid(), v_sisi, trim(p_isi))
  returning id into v_id;

  return v_id;
end$$;
grant execute on function public.kirim_pesan(uuid, text) to authenticated;

-- Tandai sudah dibaca oleh pihak yang sedang membuka utas.
create or replace function public.tandai_percakapan_dibaca(p_percakapan_id uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.bisa_lihat_percakapan(p_percakapan_id) then
    raise exception 'Anda tidak memiliki akses ke percakapan ini';
  end if;

  if public.is_admin_utama() then
    update public.percakapan set belum_dibaca_kominfo = 0 where id = p_percakapan_id;
  else
    update public.percakapan set belum_dibaca_lawan = 0 where id = p_percakapan_id;
  end if;
end$$;
grant execute on function public.tandai_percakapan_dibaca(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 6. VIEW DAFTAR UTAS UNTUK DASBOR KOMINFO
-- ---------------------------------------------------------------------------
drop view if exists public.v_percakapan cascade;
create view public.v_percakapan
with (security_invoker = true) as
select
  c.*,
  coalesce(w.nama_lengkap, o.nama)       as nama_lawan,
  coalesce(o.singkatan, w.nik)           as keterangan_lawan,
  w.avatar_url                           as avatar_lawan,
  w.no_hp                                as hp_lawan,
  (select count(*) from public.pesan m where m.percakapan_id = c.id) as jumlah_pesan
from public.percakapan c
left join public.profiles w on w.id = c.warga_id
left join public.opd o      on o.id = c.opd_id;

grant select on public.v_percakapan to authenticated;

-- ---------------------------------------------------------------------------
-- 7. REALTIME
-- ---------------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['percakapan','pesan'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end$$;

notify pgrst, 'reload schema';

select 'Migrasi 17 selesai. Chat siap dipakai.' as pesan;
