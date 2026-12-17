-- ============================================================================
-- LAPOR BULUKUMBA — 13. VERIFIKASI KOMINFO BUKAN LAGI GERBANG
--
-- Alasan: aduan darurat (kebakaran, jalan putus) tidak boleh menunggu
-- admin utama. Sejak migrasi ini:
--   * laporan warga LANGSUNG berstatus 'diteruskan' ke OPD penanggung jawab
--     dan seluruh OPD yang di-tag;
--   * admin OPD boleh langsung menugaskan petugas TANPA menunggu KOMINFO;
--   * petugas langsung melihat tugasnya;
--   * kolom approved_kominfo TETAP ADA, tetapi hanya sebagai STEMPEL MUTU
--     ("sudah diverifikasi KOMINFO" / "belum") — tidak menghalangi apa pun.
--
-- Aman dijalankan ulang.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. FUNGSI AKSES — buang syarat approved_kominfo
-- ---------------------------------------------------------------------------
create or replace function public.bisa_lihat_laporan(p_laporan_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.laporan l
    where l.id = p_laporan_id
      and (
        l.pelapor_id = auth.uid()
        or public.is_super()
        or (public.auth_opd_id() is not null
            and (l.opd_id = public.auth_opd_id() or public.opd_ditag(l.id)))
      )
  );
$$;

create or replace function public.saya_petugas(p_laporan_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.laporan l
                 where l.id = p_laporan_id and l.petugas_id = auth.uid());
$$;

-- Pelapor boleh mengubah/membatalkan selama belum ada petugas yang ditunjuk.
create or replace function public.saya_pelapor_belum_verifikasi(p_laporan_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.laporan l
                 where l.id = p_laporan_id
                   and l.pelapor_id = auth.uid()
                   and l.petugas_id is null
                   and l.status in ('menunggu_verifikasi','diteruskan'));
$$;

-- ---------------------------------------------------------------------------
-- 2. LAPORAN BARU LANGSUNG KE OPD
-- ---------------------------------------------------------------------------
create or replace function public.laporan_before_insert()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_opd uuid; v_jam int;
begin
  select opd_id,
         case new.prioritas
           when 'darurat' then sla_darurat_jam
           when 'penting' then sla_penting_jam
           else sla_umum_jam
         end
    into v_opd, v_jam
  from public.jenis_laporan where id = new.jenis_laporan_id;

  if new.opd_id is null then new.opd_id := v_opd; end if;

  if new.nomor_tiket is null then
    for i in 1..5 loop
      new.nomor_tiket := public.generate_nomor_tiket();
      exit when not exists (select 1 from public.laporan where nomor_tiket = new.nomor_tiket);
      new.nomor_tiket := new.nomor_tiket || '-' || i::text;
    end loop;
  end if;

  new.batas_sla_at := coalesce(new.created_at, now())
                      + make_interval(hours => coalesce(v_jam, 168));

  -- langsung di meja OPD; verifikasi KOMINFO menyusul sebagai stempel mutu
  new.status           := 'diteruskan';
  new.approved_kominfo := false;
  return new;
end$$;

drop trigger if exists trg_laporan_before_insert on public.laporan;
create trigger trg_laporan_before_insert before insert on public.laporan
for each row execute function public.laporan_before_insert();


-- Durasi penugasan kini dihitung dari saat laporan masuk (bukan dari verifikasi).
create or replace function public.laporan_before_update()
returns trigger language plpgsql as $$
begin
  if new.approved_at is not null then
    new.durasi_verifikasi_menit := (extract(epoch from (new.approved_at - new.created_at)) / 60)::int;
  end if;
  if new.assigned_at is not null then
    new.durasi_penugasan_menit := (extract(epoch from (new.assigned_at - new.created_at)) / 60)::int;
  end if;
  if new.selesai_at is not null then
    new.durasi_total_menit := (extract(epoch from (new.selesai_at - new.created_at)) / 60)::int;
    if new.assigned_at is not null then
      new.durasi_pengerjaan_menit := (extract(epoch from (new.selesai_at - new.assigned_at)) / 60)::int;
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

alter table public.laporan alter column status set default 'diteruskan';

-- ---------------------------------------------------------------------------
-- 3. NOTIFIKASI SAAT LAPORAN MASUK — OPD & petugas, bukan lagi antrean KOMINFO
-- ---------------------------------------------------------------------------
create or replace function public.laporan_after_insert()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_isi text;
begin
  v_isi := new.nomor_tiket || ' — ' || new.judul;

  insert into public.laporan_riwayat(laporan_id, status_lama, status_baru, oleh, catatan)
  values (new.id, null, new.status, new.pelapor_id, 'Laporan dibuat dan diteruskan ke OPD');

  -- seluruh admin & pegawai OPD penanggung jawab + OPD yang di-tag
  insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
  select p.id,
         case when new.prioritas = 'darurat'
              then 'DARURAT — laporan masuk untuk OPD Anda'
              else 'Laporan baru untuk OPD Anda' end,
         v_isi, 'laporan', new.id, 'laporan'
  from public.profiles p
  where p.is_active
    and p.role in ('admin_opd','pegawai_opd')
    and (p.opd_id = new.opd_id
         or p.opd_id in (select opd_id from public.laporan_opd_tag
                         where laporan_id = new.id));

  -- admin utama / KOMINFO: pemberitahuan, bukan antrean persetujuan
  insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
  select p.id, 'Laporan baru masuk', v_isi, 'laporan', new.id, 'laporan'
  from public.profiles p
  where p.role = 'admin_utama' and p.is_active;

  return new;
end$$;

drop trigger if exists trg_laporan_after_insert on public.laporan;
create trigger trg_laporan_after_insert after insert on public.laporan
for each row execute function public.laporan_after_insert();

-- ---------------------------------------------------------------------------
-- 4. NOTIFIKASI SAAT LAPORAN DIPERBARUI — tambah pesan penugasan yang jelas
-- ---------------------------------------------------------------------------
create or replace function public.laporan_after_update()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_judul text; v_isi text;
begin
  v_isi := new.nomor_tiket || ' — ' || new.judul;

  if new.status is distinct from old.status then
    insert into public.laporan_riwayat(laporan_id, status_lama, status_baru, oleh, catatan)
    values (new.id, old.status, new.status, auth.uid(), new.alasan_penolakan);

    v_judul := case new.status
      when 'diteruskan' then 'Laporan Anda diteruskan ke OPD'
      when 'ditolak'    then 'Laporan Anda ditolak'
      when 'diproses'   then 'Laporan Anda sedang ditangani'
      when 'selesai'    then 'Laporan Anda telah diselesaikan'
      else 'Status laporan diperbarui' end;

    insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
    values (new.pelapor_id, v_judul, v_isi, 'laporan', new.id, 'laporan');
  end if;

  -- penugasan petugas
  if new.petugas_id is distinct from old.petugas_id and new.petugas_id is not null then
    insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
    values (new.petugas_id,
            case when new.prioritas = 'darurat'
                 then 'DARURAT — Anda ditugaskan menangani laporan'
                 else 'Anda ditugaskan menangani laporan' end,
            v_isi, 'laporan', new.id, 'laporan');
  end if;

  -- stempel verifikasi KOMINFO (informasional saja)
  if new.approved_kominfo and not old.approved_kominfo then
    insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
    values (new.pelapor_id, 'Laporan Anda terverifikasi KOMINFO',
            v_isi, 'laporan', new.id, 'laporan');
  end if;

  return new;
end$$;

drop trigger if exists trg_laporan_after_update on public.laporan;
create trigger trg_laporan_after_update after update on public.laporan
for each row execute function public.laporan_after_update();

-- ---------------------------------------------------------------------------
-- 5. POLICY — OPD melihat dan BERTINDAK tanpa menunggu verifikasi
-- ---------------------------------------------------------------------------
drop policy if exists laporan_select_opd on public.laporan;
create policy laporan_select_opd on public.laporan
  for select to authenticated
  using (
    public.auth_opd_id() is not null
    and (opd_id = public.auth_opd_id() or public.opd_ditag(laporan.id))
  );

drop policy if exists laporan_update_admin_opd on public.laporan;
create policy laporan_update_admin_opd on public.laporan
  for update to authenticated
  using (public.is_admin_opd()
         and (opd_id = public.auth_opd_id() or public.opd_ditag(laporan.id)))
  with check (public.is_admin_opd());

drop policy if exists laporan_update_pelapor on public.laporan;
create policy laporan_update_pelapor on public.laporan
  for update to authenticated
  using (pelapor_id = auth.uid()
         and petugas_id is null
         and status in ('menunggu_verifikasi','diteruskan'))
  with check (pelapor_id = auth.uid());

comment on column public.laporan.approved_kominfo is
  'Stempel mutu KOMINFO. Tidak menghalangi OPD melihat atau menindaklanjuti laporan.';

-- ---------------------------------------------------------------------------
-- 6. STATISTIK OPD — hitung semua laporan, bukan hanya yang terverifikasi
-- ---------------------------------------------------------------------------
create or replace view public.v_statistik_opd
with (security_invoker = true) as
select
  o.id as opd_id, o.nama as opd_nama, o.singkatan,
  count(l.id)                                                        as total_laporan,
  count(*) filter (where l.status = 'menunggu_verifikasi')           as menunggu_verifikasi,
  count(*) filter (where l.status = 'diteruskan')                    as belum_ditangani,
  count(*) filter (where l.status = 'diproses')                      as diproses,
  count(*) filter (where l.status = 'selesai')                       as selesai,
  count(*) filter (where l.status = 'ditolak')                       as ditolak,
  count(*) filter (where l.prioritas = 'darurat' and l.status <> 'selesai') as darurat_aktif,
  count(*) filter (where l.is_tepat_waktu is true)                   as tepat_waktu,
  count(*) filter (where l.is_tepat_waktu is false)                  as terlambat,
  round(avg(l.durasi_total_menit) filter (where l.status='selesai')/60.0, 2) as rata_jam_penyelesaian,
  round(avg(l.rating) filter (where l.rating is not null), 2)        as rata_rating,
  count(*) filter (where l.id is not null and not l.approved_kominfo
                     and l.status not in ('ditolak','dibatalkan'))   as belum_terverifikasi
from public.opd o
left join public.laporan l on l.opd_id = o.id
group by o.id, o.nama, o.singkatan;

-- ---------------------------------------------------------------------------
-- 7. UCAPAN BUPATI & PENGUMUMAN JUGA SAMPAI KE PEGAWAI OPD
--
--    Aturan: penargetan komunal/personal tetap menyaring warga seperti biasa;
--    pegawai & admin OPD ikut menerima bila ucapan bersifat broadcast
--    (tanpa saringan apa pun) atau bila id-nya disebut langsung.
-- ---------------------------------------------------------------------------
create or replace function public.fanout_ucapan(p_ucapan_id uuid)
returns integer language plpgsql security definer set search_path = public as $$
declare t jsonb; n int; v_broadcast boolean;
begin
  if not public.is_super() then
    raise exception 'Hanya admin utama / bupati yang dapat mengirim ucapan';
  end if;

  select target into t from public.ucapan where id = p_ucapan_id;
  if t is null then raise exception 'Ucapan tidak ditemukan'; end if;

  v_broadcast :=
       coalesce(jsonb_array_length(t->'profile_ids'),0) = 0
   and coalesce(jsonb_array_length(t->'desa_ids'),0) = 0
   and coalesce(jsonb_array_length(t->'kecamatan_ids'),0) = 0
   and coalesce(jsonb_array_length(t->'pekerjaan_ids'),0) = 0
   and t->>'gender' is null
   and t->>'usia_min' is null
   and t->>'usia_max' is null;

  insert into public.ucapan_penerima (ucapan_id, profile_id)
  select p_ucapan_id, p.id
  from public.profiles p
  where p.is_active
    and (
      -- pegawai & admin OPD: broadcast, atau disebut namanya
      (p.role in ('pegawai_opd','admin_opd')
       and (v_broadcast
            or p.id in (select x::uuid from jsonb_array_elements_text(t->'profile_ids') x)))
      or
      -- masyarakat: saringan penuh seperti semula
      (p.role = 'masyarakat'
       and (coalesce(jsonb_array_length(t->'profile_ids'),0) = 0
            or p.id in (select x::uuid from jsonb_array_elements_text(t->'profile_ids') x))
       and (coalesce(jsonb_array_length(t->'desa_ids'),0) = 0
            or p.desa_id in (select x::uuid from jsonb_array_elements_text(t->'desa_ids') x))
       and (coalesce(jsonb_array_length(t->'kecamatan_ids'),0) = 0
            or p.kecamatan_id in (select x::uuid from jsonb_array_elements_text(t->'kecamatan_ids') x))
       and (coalesce(jsonb_array_length(t->'pekerjaan_ids'),0) = 0
            or p.pekerjaan_id in (select x::uuid from jsonb_array_elements_text(t->'pekerjaan_ids') x))
       and (t->>'gender' is null or p.jenis_kelamin::text = t->>'gender')
       and (t->>'usia_min' is null or p.tanggal_lahir is not null
            and extract(year from age(p.tanggal_lahir)) >= (t->>'usia_min')::int)
       and (t->>'usia_max' is null or p.tanggal_lahir is not null
            and extract(year from age(p.tanggal_lahir)) <= (t->>'usia_max')::int))
    )
  on conflict (ucapan_id, profile_id) do nothing;

  get diagnostics n = row_count;

  insert into public.notifikasi (profile_id, judul, isi, tipe, ref_id, ref_tabel)
  select up.profile_id, u.judul, left(u.isi, 160), 'ucapan', u.id, 'ucapan'
  from public.ucapan_penerima up join public.ucapan u on u.id = up.ucapan_id
  where up.ucapan_id = p_ucapan_id;

  update public.ucapan
     set is_published = true,
         published_at = coalesce(published_at, now()),
         total_penerima = (select count(*) from public.ucapan_penerima where ucapan_id = p_ucapan_id)
   where id = p_ucapan_id;

  return n;
end$$;
grant execute on function public.fanout_ucapan(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 8. PENGUMUMAN (informasi) TERBIT → NOTIFIKASI KE SEMUA WARGA & PEGAWAI
-- ---------------------------------------------------------------------------
create or replace function public.informasi_after_publish()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.is_published and not coalesce(old.is_published, false) then
    insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
    select p.id,
           case when new.jenis = 'pembangunan'
                then 'Informasi pembangunan baru' else 'Pengumuman baru' end,
           new.judul, 'informasi', new.id, 'informasi'
    from public.profiles p
    where p.is_active and p.role in ('masyarakat','pegawai_opd','admin_opd');
  end if;
  return new;
end$$;

drop trigger if exists trg_informasi_after_publish on public.informasi;
create trigger trg_informasi_after_publish after insert or update on public.informasi
for each row execute function public.informasi_after_publish();

-- ---------------------------------------------------------------------------
-- 9. REALTIME — pastikan tabel yang dipantau aplikasi ikut dipublikasikan
-- ---------------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array[
    'laporan','laporan_foto','laporan_opd_tag','laporan_riwayat',
    'penyelesaian','penyelesaian_foto',
    'notifikasi','informasi','ucapan','ucapan_penerima','profiles'
  ] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end$$;

alter table public.laporan          replica identity full;
alter table public.notifikasi       replica identity full;
alter table public.ucapan_penerima  replica identity full;
alter table public.informasi        replica identity full;
alter table public.penyelesaian     replica identity full;

-- ---------------------------------------------------------------------------
-- 10. RAPIKAN DATA LAMA — laporan yang masih menunggu verifikasi diteruskan
-- ---------------------------------------------------------------------------
update public.laporan
   set status = 'diteruskan'
 where status = 'menunggu_verifikasi';
