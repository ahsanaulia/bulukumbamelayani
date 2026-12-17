-- ============================================================================
-- LAPOR BULUKUMBA — 19. CHAT 4 JALUR
--
--   warga_kominfo  : warga   ↔ admin utama Kominfo        (sudah ada)
--   kominfo_opd    : Kominfo ↔ admin OPD, per-OPD         (sudah ada)
--   opd_warga      : admin OPD  ↔ warga pelapor, per-laporan      (baru)
--   petugas_warga  : tim petugas ↔ warga pelapor, per-laporan     (baru)
--
-- Jalankan SETELAH 18. Aman dijalankan ulang.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. KOLOM & CONSTRAINT
-- ---------------------------------------------------------------------------
alter table public.percakapan
  add column if not exists laporan_id uuid references public.laporan(id) on delete cascade;

create index if not exists idx_percakapan_laporan
  on public.percakapan (laporan_id) where laporan_id is not null;

alter table public.percakapan drop constraint if exists chk_percakapan_pihak;
alter table public.percakapan add constraint chk_percakapan_pihak check (
  (jenis = 'warga_kominfo' and warga_id is not null and opd_id is null     and laporan_id is null) or
  (jenis = 'kominfo_opd'   and opd_id   is not null and warga_id is null  and laporan_id is null) or
  (jenis = 'opd_warga'     and opd_id   is not null and warga_id is not null and laporan_id is not null) or
  (jenis = 'petugas_warga' and warga_id is not null and laporan_id is not null)
);

create unique index if not exists uq_percakapan_opd_warga_laporan
  on public.percakapan (laporan_id) where jenis = 'opd_warga';
create unique index if not exists uq_percakapan_petugas_warga_laporan
  on public.percakapan (laporan_id) where jenis = 'petugas_warga';

alter table public.pesan drop constraint if exists pesan_sisi_check;
alter table public.pesan add constraint pesan_sisi_check
  check (sisi in ('warga','kominfo','opd','petugas'));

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
        or (c.jenis = 'opd_warga' and (
              c.warga_id = auth.uid()
              or (public.is_admin_opd() and c.opd_id = public.auth_opd_id())
            ))
        or (c.jenis = 'petugas_warga' and (
              c.warga_id = auth.uid()
              or exists (
                select 1 from public.laporan_petugas lp
                where lp.laporan_id = c.laporan_id and lp.petugas_id = auth.uid()
              )
            ))
      )
  );
$$;

-- ---------------------------------------------------------------------------
-- 3. POLICY (percakapan) — pesan tetap pakai bisa_lihat_percakapan()
-- ---------------------------------------------------------------------------
drop policy if exists percakapan_select on public.percakapan;
create policy percakapan_select on public.percakapan
  for select to authenticated
  using (
    public.is_admin_utama()
    or (jenis = 'warga_kominfo' and warga_id = auth.uid())
    or (jenis = 'kominfo_opd' and public.is_admin_opd() and opd_id = public.auth_opd_id())
    or (jenis = 'opd_warga' and (
          warga_id = auth.uid()
          or (public.is_admin_opd() and opd_id = public.auth_opd_id())
        ))
    or (jenis = 'petugas_warga' and (
          warga_id = auth.uid()
          or exists (
            select 1 from public.laporan_petugas lp
            where lp.laporan_id = percakapan.laporan_id and lp.petugas_id = auth.uid()
          )
        ))
  );

drop policy if exists percakapan_insert on public.percakapan;
create policy percakapan_insert on public.percakapan
  for insert to authenticated
  with check (
    public.is_admin_utama()
    or (jenis = 'warga_kominfo' and warga_id = auth.uid() and public.auth_role() = 'masyarakat')
    or (jenis = 'kominfo_opd' and public.is_admin_opd() and opd_id = public.auth_opd_id())
    or (jenis = 'opd_warga' and public.is_admin_opd() and opd_id = public.auth_opd_id())
    or (jenis = 'opd_warga' and public.auth_role() = 'masyarakat' and warga_id = auth.uid())
    or (jenis = 'petugas_warga' and public.auth_role() = 'masyarakat' and warga_id = auth.uid())
    or (jenis = 'petugas_warga' and exists (
          select 1 from public.laporan_petugas lp
          where lp.laporan_id = percakapan.laporan_id and lp.petugas_id = auth.uid()
        ))
  );

drop policy if exists percakapan_update on public.percakapan;
create policy percakapan_update on public.percakapan
  for update to authenticated
  using (
    public.is_admin_utama()
    or (jenis = 'warga_kominfo' and warga_id = auth.uid())
    or (jenis = 'kominfo_opd' and public.is_admin_opd() and opd_id = public.auth_opd_id())
    or (jenis = 'opd_warga' and (
          warga_id = auth.uid()
          or (public.is_admin_opd() and opd_id = public.auth_opd_id())
        ))
    or (jenis = 'petugas_warga' and (
          warga_id = auth.uid()
          or exists (
            select 1 from public.laporan_petugas lp
            where lp.laporan_id = percakapan.laporan_id and lp.petugas_id = auth.uid()
          )
        ))
  )
  with check (true);

-- ---------------------------------------------------------------------------
-- 4. PEMICU: ringkasan utas, penghitung belum dibaca, notifikasi
--
-- "Pihak resmi" per jenis: warga_kominfo/kominfo_opd → kominfo,
-- opd_warga → opd, petugas_warga → petugas. belum_dibaca_lawan = pesan dari
-- pihak resmi yang belum dibaca lawannya; belum_dibaca_kominfo = pesan dari
-- pihak non-resmi yang belum dibaca pihak resmi (nama kolom dipertahankan
-- demi kompatibilitas, dipakai untuk ketiga jalur lain juga).
-- ---------------------------------------------------------------------------
create or replace function public.pesan_after_insert()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  c public.percakapan;
  v_nama text;
  v_resmi text;
begin
  select * into c from public.percakapan where id = new.percakapan_id;

  v_resmi := case c.jenis
               when 'warga_kominfo' then 'kominfo'
               when 'kominfo_opd'   then 'kominfo'
               when 'opd_warga'     then 'opd'
               when 'petugas_warga' then 'petugas'
             end;

  update public.percakapan
     set pesan_terakhir       = left(new.isi, 160),
         pesan_terakhir_at    = new.created_at,
         belum_dibaca_lawan   = case when new.sisi = v_resmi
                                   then belum_dibaca_lawan + 1 else belum_dibaca_lawan end,
         belum_dibaca_kominfo = case when new.sisi <> v_resmi
                                   then belum_dibaca_kominfo + 1 else belum_dibaca_kominfo end
   where id = new.percakapan_id;

  select nama_lengkap into v_nama from public.profiles where id = new.pengirim_id;

  if new.sisi = v_resmi then
    if c.jenis = 'warga_kominfo' then
      insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
      values (c.warga_id, 'Balasan dari admin', left(new.isi, 160), 'pesan', c.id, 'percakapan');
    elsif c.jenis = 'kominfo_opd' then
      insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
      select p.id, 'Pesan dari Dinas Kominfo', left(new.isi, 160), 'pesan', c.id, 'percakapan'
      from public.profiles p
      where p.is_active and p.role = 'admin_opd' and p.opd_id = c.opd_id;
    elsif c.jenis = 'opd_warga' then
      insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
      values (c.warga_id, 'Balasan dari OPD', left(new.isi, 160), 'pesan', c.id, 'percakapan');
    elsif c.jenis = 'petugas_warga' then
      insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
      values (c.warga_id, 'Balasan dari petugas lapangan', left(new.isi, 160), 'pesan', c.id, 'percakapan');
    end if;
  else
    if c.jenis = 'warga_kominfo' then
      insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
      select p.id, 'Pesan baru dari warga' || coalesce(' · ' || v_nama, ''),
             left(new.isi, 160), 'pesan', c.id, 'percakapan'
      from public.profiles p where p.is_active and p.role = 'admin_utama';
    elsif c.jenis = 'kominfo_opd' then
      insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
      select p.id, 'Pesan baru dari OPD', left(new.isi, 160), 'pesan', c.id, 'percakapan'
      from public.profiles p where p.is_active and p.role = 'admin_utama';
    elsif c.jenis = 'opd_warga' then
      insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
      select p.id, 'Pesan baru dari warga' || coalesce(' · ' || v_nama, ''),
             left(new.isi, 160), 'pesan', c.id, 'percakapan'
      from public.profiles p where p.is_active and p.role = 'admin_opd' and p.opd_id = c.opd_id;
    elsif c.jenis = 'petugas_warga' then
      insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
      select lp.petugas_id, 'Pesan baru dari warga' || coalesce(' · ' || v_nama, ''),
             left(new.isi, 160), 'pesan', c.id, 'percakapan'
      from public.laporan_petugas lp where lp.laporan_id = c.laporan_id;
    end if;
  end if;

  return new;
end$$;

-- ---------------------------------------------------------------------------
-- 5. RPC BARU: buka/buat utas opd_warga & petugas_warga
-- ---------------------------------------------------------------------------
create or replace function public.percakapan_opd_warga(p_laporan_id uuid)
returns uuid language plpgsql security definer set search_path = public as $$
declare v_role app_role; v_laporan public.laporan; v_id uuid;
begin
  v_role := public.auth_role();
  select * into v_laporan from public.laporan where id = p_laporan_id;
  if v_laporan.id is null then
    raise exception 'Laporan tidak ditemukan';
  end if;
  if v_laporan.opd_id is null then
    raise exception 'Laporan belum diteruskan ke OPD';
  end if;

  if v_role = 'masyarakat' then
    if v_laporan.pelapor_id <> auth.uid() then
      raise exception 'Anda bukan pelapor aduan ini';
    end if;
  elsif v_role = 'admin_opd' then
    if public.auth_opd_id() <> v_laporan.opd_id then
      raise exception 'Aduan ini bukan milik OPD Anda';
    end if;
  else
    raise exception 'Peran ini tidak dapat membuka percakapan ini';
  end if;

  select id into v_id from public.percakapan
   where jenis = 'opd_warga' and laporan_id = p_laporan_id;
  if v_id is null then
    insert into public.percakapan(jenis, warga_id, opd_id, laporan_id)
    values ('opd_warga', v_laporan.pelapor_id, v_laporan.opd_id, p_laporan_id)
    returning id into v_id;
  end if;
  return v_id;
end$$;
grant execute on function public.percakapan_opd_warga(uuid) to authenticated;

create or replace function public.percakapan_petugas_warga(p_laporan_id uuid)
returns uuid language plpgsql security definer set search_path = public as $$
declare v_role app_role; v_laporan public.laporan; v_id uuid; v_ditugaskan boolean;
begin
  v_role := public.auth_role();
  select * into v_laporan from public.laporan where id = p_laporan_id;
  if v_laporan.id is null then
    raise exception 'Laporan tidak ditemukan';
  end if;

  if v_role = 'masyarakat' then
    if v_laporan.pelapor_id <> auth.uid() then
      raise exception 'Anda bukan pelapor aduan ini';
    end if;
    if not exists (select 1 from public.laporan_petugas where laporan_id = p_laporan_id) then
      raise exception 'Belum ada petugas yang ditugaskan pada aduan ini';
    end if;
  elsif v_role = 'pegawai_opd' then
    select exists (
      select 1 from public.laporan_petugas
      where laporan_id = p_laporan_id and petugas_id = auth.uid()
    ) into v_ditugaskan;
    if not v_ditugaskan then
      raise exception 'Anda tidak ditugaskan pada aduan ini';
    end if;
  else
    raise exception 'Peran ini tidak dapat membuka percakapan ini';
  end if;

  select id into v_id from public.percakapan
   where jenis = 'petugas_warga' and laporan_id = p_laporan_id;
  if v_id is null then
    insert into public.percakapan(jenis, warga_id, opd_id, laporan_id)
    values ('petugas_warga', v_laporan.pelapor_id, v_laporan.opd_id, p_laporan_id)
    returning id into v_id;
  end if;
  return v_id;
end$$;
grant execute on function public.percakapan_petugas_warga(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 6. KIRIM PESAN & TANDAI DIBACA — tambah sisi 'petugas' & jalur baru
-- ---------------------------------------------------------------------------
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
              when 'pegawai_opd' then 'petugas'
              else null end;
  if v_sisi is null then
    raise exception 'Peran ini tidak dapat mengirim pesan';
  end if;

  insert into public.pesan(percakapan_id, pengirim_id, sisi, isi)
  values (p_percakapan_id, auth.uid(), v_sisi, trim(p_isi))
  returning id into v_id;

  return v_id;
end$$;

create or replace function public.tandai_percakapan_dibaca(p_percakapan_id uuid)
returns void language plpgsql security definer set search_path = public as $$
declare v_jenis jenis_percakapan; v_role app_role;
begin
  if not public.bisa_lihat_percakapan(p_percakapan_id) then
    raise exception 'Anda tidak memiliki akses ke percakapan ini';
  end if;
  select jenis into v_jenis from public.percakapan where id = p_percakapan_id;
  v_role := public.auth_role();

  if (v_jenis in ('warga_kominfo','kominfo_opd') and v_role = 'admin_utama')
     or (v_jenis = 'opd_warga' and v_role = 'admin_opd')
     or (v_jenis = 'petugas_warga' and v_role = 'pegawai_opd') then
    update public.percakapan set belum_dibaca_kominfo = 0 where id = p_percakapan_id;
  else
    update public.percakapan set belum_dibaca_lawan = 0 where id = p_percakapan_id;
  end if;
end$$;

-- ---------------------------------------------------------------------------
-- 7. VIEW DAFTAR UTAS — nama/avatar lawan tergantung sudut pandang penonton
-- ---------------------------------------------------------------------------
drop view if exists public.v_percakapan cascade;
create view public.v_percakapan
with (security_invoker = true) as
select
  c.*,
  case
    when c.warga_id = auth.uid() then
      case c.jenis
        when 'warga_kominfo' then 'Admin Dinas Kominfo'
        when 'opd_warga'     then o.nama
        when 'petugas_warga' then 'Petugas lapangan'
        else o.nama
      end
    else coalesce(w.nama_lengkap, o.nama)
  end as nama_lawan,
  case
    when c.warga_id = auth.uid() then
      case c.jenis
        when 'warga_kominfo' then 'Dinas Kominfo'
        when 'opd_warga'     then o.singkatan
        when 'petugas_warga' then 'Tim penanganan aduan Anda'
        else o.singkatan
      end
    else case c.jenis when 'kominfo_opd' then o.singkatan else w.nik end
  end as keterangan_lawan,
  case when c.warga_id = auth.uid() then null else w.avatar_url end as avatar_lawan,
  case when c.warga_id = auth.uid() then null else w.no_hp end as hp_lawan,
  (select count(*) from public.pesan m where m.percakapan_id = c.id) as jumlah_pesan
from public.percakapan c
left join public.profiles w on w.id = c.warga_id
left join public.opd o      on o.id = c.opd_id;

grant select on public.v_percakapan to authenticated;

notify pgrst, 'reload schema';

select 'Migrasi 19 selesai. Chat 4 jalur siap.' as pesan;
