-- ============================================================================
-- LAPOR BULUKUMBA — 22. CHAT: jalur pegawai_opd ↔ admin OPD
--
--   pegawai_admin : pegawai (petugas) ↔ admin OPD, per-pegawai (satu utas
--                   tetap, seperti warga_kominfo — bukan per-laporan).
--   Kolom `warga_id` dipakai ulang untuk menyimpan id pegawai (kolom generik
--   ke profiles, tidak dibatasi role pada level kolom — hanya oleh
--   chk_percakapan_pihak berdasarkan jenis).
--
-- Jalankan SETELAH 21. Aman dijalankan ulang.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. CONSTRAINT & INDEX
-- ---------------------------------------------------------------------------
alter table public.percakapan drop constraint if exists chk_percakapan_pihak;
alter table public.percakapan add constraint chk_percakapan_pihak check (
  (jenis = 'warga_kominfo' and warga_id is not null and opd_id is null     and laporan_id is null) or
  (jenis = 'kominfo_opd'   and opd_id   is not null and warga_id is null  and laporan_id is null) or
  (jenis = 'opd_warga'     and opd_id   is not null and warga_id is not null and laporan_id is not null) or
  (jenis = 'petugas_warga' and warga_id is not null and laporan_id is not null) or
  (jenis = 'pegawai_admin' and warga_id is not null and opd_id is not null and laporan_id is null)
);

create unique index if not exists uq_percakapan_pegawai_admin
  on public.percakapan (warga_id) where jenis = 'pegawai_admin';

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
        or (c.jenis = 'pegawai_admin' and (
              c.warga_id = auth.uid()
              or (public.is_admin_opd() and c.opd_id = public.auth_opd_id())
            ))
      )
  );
$$;

-- ---------------------------------------------------------------------------
-- 3. POLICY (percakapan)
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
    or (jenis = 'pegawai_admin' and (
          warga_id = auth.uid()
          or (public.is_admin_opd() and opd_id = public.auth_opd_id())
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
    or (jenis = 'pegawai_admin' and public.auth_role() = 'pegawai_opd' and warga_id = auth.uid())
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
    or (jenis = 'pegawai_admin' and (
          warga_id = auth.uid()
          or (public.is_admin_opd() and opd_id = public.auth_opd_id())
        ))
  )
  with check (true);

-- ---------------------------------------------------------------------------
-- 4. PEMICU: tambah jalur pegawai_admin ("pihak resmi" = opd)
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
               when 'pegawai_admin' then 'opd'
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
    elsif c.jenis = 'pegawai_admin' then
      insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
      values (c.warga_id, 'Balasan dari admin OPD', left(new.isi, 160), 'pesan', c.id, 'percakapan');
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
    elsif c.jenis = 'pegawai_admin' then
      insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
      select p.id, 'Pesan baru dari pegawai' || coalesce(' · ' || v_nama, ''),
             left(new.isi, 160), 'pesan', c.id, 'percakapan'
      from public.profiles p where p.is_active and p.role = 'admin_opd' and p.opd_id = c.opd_id;
    end if;
  end if;

  return new;
end$$;

-- ---------------------------------------------------------------------------
-- 5. RPC: percakapan_saya() — tambah cabang pegawai_opd
-- ---------------------------------------------------------------------------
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

  if v_role = 'pegawai_opd' then
    v_opd := public.auth_opd_id();
    if v_opd is null then
      raise exception 'Akun pegawai belum terhubung ke OPD';
    end if;
    select id into v_id from public.percakapan
     where jenis = 'pegawai_admin' and warga_id = auth.uid();
    if v_id is null then
      insert into public.percakapan(jenis, warga_id, opd_id)
      values ('pegawai_admin', auth.uid(), v_opd) returning id into v_id;
    end if;
    return v_id;
  end if;

  raise exception 'Peran ini tidak memiliki utas percakapan sendiri';
end$$;
grant execute on function public.percakapan_saya() to authenticated;

-- ---------------------------------------------------------------------------
-- 6. tandai_percakapan_dibaca() — tambah cabang pegawai_admin
-- ---------------------------------------------------------------------------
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
     or (v_jenis = 'petugas_warga' and v_role = 'pegawai_opd')
     or (v_jenis = 'pegawai_admin' and v_role = 'admin_opd') then
    update public.percakapan set belum_dibaca_kominfo = 0 where id = p_percakapan_id;
  else
    update public.percakapan set belum_dibaca_lawan = 0 where id = p_percakapan_id;
  end if;
end$$;

-- ---------------------------------------------------------------------------
-- 7. VIEW DAFTAR UTAS — tambah cabang pegawai_admin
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
        when 'pegawai_admin' then o.nama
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
        when 'pegawai_admin' then o.singkatan
        else o.singkatan
      end
    else case c.jenis
           when 'kominfo_opd'   then o.singkatan
           when 'pegawai_admin' then coalesce(w.jabatan, 'Pegawai OPD')
           else w.nik
         end
  end as keterangan_lawan,
  case when c.warga_id = auth.uid() then null else w.avatar_url end as avatar_lawan,
  case when c.warga_id = auth.uid() then null else w.no_hp end as hp_lawan,
  (select count(*) from public.pesan m where m.percakapan_id = c.id) as jumlah_pesan
from public.percakapan c
left join public.profiles w on w.id = c.warga_id
left join public.opd o      on o.id = c.opd_id;

grant select on public.v_percakapan to authenticated;

notify pgrst, 'reload schema';

select 'Migrasi 22 selesai. Jalur pegawai_admin siap.' as pesan;
