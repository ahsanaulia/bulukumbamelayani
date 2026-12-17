-- ============================================================================
-- LAPOR BULUKUMBA — 05. FUNCTIONS, TRIGGERS, VIEW DASHBOARD
-- ============================================================================

-- ---------------------------------------------------------------------------
-- HELPER ROLE (SECURITY DEFINER → bypass RLS, mencegah rekursi policy)
-- ---------------------------------------------------------------------------
create or replace function public.auth_role()
returns app_role language sql stable security definer set search_path = public as $$
  select role from public.profiles where id = auth.uid();
$$;

create or replace function public.auth_opd_id()
returns uuid language sql stable security definer set search_path = public as $$
  select opd_id from public.profiles where id = auth.uid();
$$;

-- KOMINFO (admin utama) & Bupati = akses seluruh kabupaten
create or replace function public.is_super()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select role in ('admin_utama','bupati') from public.profiles where id = auth.uid()), false);
$$;

-- hanya admin utama KOMINFO yang boleh menulis data global
create or replace function public.is_admin_utama()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select role = 'admin_utama' from public.profiles where id = auth.uid()), false);
$$;

create or replace function public.is_admin_opd()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select role = 'admin_opd' from public.profiles where id = auth.uid()), false);
$$;

-- ---------------------------------------------------------------------------
-- HELPER AKSES LAPORAN
-- Semua SECURITY DEFINER: dipakai di dalam RLS policy agar tidak terjadi
-- rekursi tak hingga antara tabel laporan ↔ laporan_opd_tag ↔ profiles.
-- ---------------------------------------------------------------------------

-- apakah OPD user ikut di-tag pada laporan ini (tidak menyentuh tabel laporan)
create or replace function public.opd_ditag(p_laporan_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.laporan_opd_tag t
    where t.laporan_id = p_laporan_id and t.opd_id = public.auth_opd_id()
  );
$$;

-- laporan menjadi urusan OPD user (OPD utama ATAU di-tag)
create or replace function public.laporan_milik_opd(p_laporan_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.laporan l
    where l.id = p_laporan_id
      and (l.opd_id = public.auth_opd_id() or public.opd_ditag(l.id))
  );
$$;

-- hak BACA penuh atas sebuah laporan (dipakai policy tabel anak)
create or replace function public.bisa_lihat_laporan(p_laporan_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.laporan l
    where l.id = p_laporan_id
      and (
        l.pelapor_id = auth.uid()
        or public.is_super()
        or (public.auth_opd_id() is not null and l.approved_kominfo
            and (l.opd_id = public.auth_opd_id() or public.opd_ditag(l.id)))
      )
  );
$$;

-- user adalah pelapor laporan ini
create or replace function public.saya_pelapor(p_laporan_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.laporan l
                 where l.id = p_laporan_id and l.pelapor_id = auth.uid());
$$;

create or replace function public.saya_pelapor_belum_verifikasi(p_laporan_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.laporan l
                 where l.id = p_laporan_id and l.pelapor_id = auth.uid()
                   and l.status = 'menunggu_verifikasi');
$$;

-- user ditugaskan sebagai petugas laporan ini
create or replace function public.saya_petugas(p_laporan_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.laporan l
                 where l.id = p_laporan_id and l.petugas_id = auth.uid()
                   and l.approved_kominfo);
$$;

-- profil ini adalah pelapor pada salah satu laporan OPD user (agar OPD bisa
-- melihat identitas pelapor tanpa membuka seluruh tabel profiles)
create or replace function public.pelapor_di_opd_saya(p_profile_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select public.auth_opd_id() is not null and exists (
    select 1 from public.laporan l
    where l.pelapor_id = p_profile_id
      and (l.opd_id = public.auth_opd_id() or public.opd_ditag(l.id))
  );
$$;

-- akses ke penyelesaian (dipakai policy penyelesaian_foto)
create or replace function public.bisa_lihat_penyelesaian(p_penyelesaian_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.penyelesaian p
                 where p.id = p_penyelesaian_id
                   and public.bisa_lihat_laporan(p.laporan_id));
$$;

create or replace function public.saya_petugas_penyelesaian(p_penyelesaian_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.penyelesaian p
                 where p.id = p_penyelesaian_id and p.petugas_id = auth.uid());
$$;

-- ---------------------------------------------------------------------------
-- UPDATED_AT
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end$$;

do $$
declare t text;
begin
  foreach t in array array['daerah','opd','jenis_laporan','profiles','laporan',
                           'penyelesaian','informasi','ucapan']
  loop
    execute format('drop trigger if exists trg_%1$s_updated_at on public.%1$s', t);
    execute format('create trigger trg_%1$s_updated_at before update on public.%1$s
                    for each row execute function public.set_updated_at()', t);
  end loop;
end$$;

-- ---------------------------------------------------------------------------
-- NOMOR TIKET: BLK-YYYYMMDD-0001 (WITA)
-- ---------------------------------------------------------------------------
create or replace function public.generate_nomor_tiket()
returns text language plpgsql security definer set search_path = public as $$
declare
  v_tgl  text := to_char(now() at time zone 'Asia/Makassar', 'YYYYMMDD');
  v_urut int;
begin
  select count(*) + 1 into v_urut
  from public.laporan
  where (created_at at time zone 'Asia/Makassar')::date
      = (now() at time zone 'Asia/Makassar')::date;
  return 'BLK-' || v_tgl || '-' || lpad(v_urut::text, 4, '0');
end$$;

-- ---------------------------------------------------------------------------
-- LAPORAN: BEFORE INSERT — tiket, OPD default, batas SLA
-- ---------------------------------------------------------------------------
create or replace function public.laporan_before_insert()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_opd uuid;
  v_jam int;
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

  new.batas_sla_at := coalesce(new.created_at, now()) + make_interval(hours => coalesce(v_jam, 168));
  new.status := 'menunggu_verifikasi';
  new.approved_kominfo := false;
  return new;
end$$;

drop trigger if exists trg_laporan_before_insert on public.laporan;
create trigger trg_laporan_before_insert before insert on public.laporan
for each row execute function public.laporan_before_insert();

-- ---------------------------------------------------------------------------
-- LAPORAN: BEFORE UPDATE — hitung durasi kinerja
-- ---------------------------------------------------------------------------
create or replace function public.laporan_before_update()
returns trigger language plpgsql as $$
begin
  if new.approved_at is not null then
    new.durasi_verifikasi_menit := (extract(epoch from (new.approved_at - new.created_at)) / 60)::int;
  end if;
  if new.assigned_at is not null and new.approved_at is not null then
    new.durasi_penugasan_menit := (extract(epoch from (new.assigned_at - new.approved_at)) / 60)::int;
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

-- ---------------------------------------------------------------------------
-- LAPORAN: AFTER INSERT / UPDATE — riwayat status + notifikasi
-- ---------------------------------------------------------------------------
create or replace function public.laporan_after_insert()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.laporan_riwayat(laporan_id, status_lama, status_baru, oleh, catatan)
  values (new.id, null, new.status, new.pelapor_id, 'Laporan dibuat');

  -- beri tahu admin KOMINFO agar memverifikasi
  insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
  select p.id,
         'Laporan baru menunggu verifikasi',
         new.nomor_tiket || ' — ' || new.judul,
         'laporan', new.id, 'laporan'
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
  if new.status is distinct from old.status then
    insert into public.laporan_riwayat(laporan_id, status_lama, status_baru, oleh, catatan)
    values (new.id, old.status, new.status, auth.uid(), new.alasan_penolakan);

    v_judul := case new.status
      when 'diteruskan' then 'Laporan Anda telah diverifikasi'
      when 'ditolak'    then 'Laporan Anda ditolak'
      when 'diproses'   then 'Laporan Anda sedang ditangani'
      when 'selesai'    then 'Laporan Anda telah diselesaikan'
      else 'Status laporan diperbarui' end;
    v_isi := new.nomor_tiket || ' — ' || new.judul;

    insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
    values (new.pelapor_id, v_judul, v_isi, 'laporan', new.id, 'laporan');

    -- laporan diteruskan → beri tahu admin & pegawai OPD terkait (utama + tag)
    if new.status = 'diteruskan' then
      insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
      select p.id, 'Laporan masuk untuk OPD Anda', v_isi, 'laporan', new.id, 'laporan'
      from public.profiles p
      where p.is_active
        and p.role in ('admin_opd','pegawai_opd')
        and (p.opd_id = new.opd_id
             or p.opd_id in (select opd_id from public.laporan_opd_tag where laporan_id = new.id));
    end if;
  end if;

  -- penugasan petugas
  if new.petugas_id is distinct from old.petugas_id and new.petugas_id is not null then
    insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
    values (new.petugas_id, 'Anda ditugaskan menangani laporan',
            new.nomor_tiket || ' — ' || new.judul, 'laporan', new.id, 'laporan');
  end if;

  return new;
end$$;

drop trigger if exists trg_laporan_after_update on public.laporan;
create trigger trg_laporan_after_update after update on public.laporan
for each row execute function public.laporan_after_update();

-- ---------------------------------------------------------------------------
-- PENYELESAIAN FINAL → tutup laporan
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
       set status = case when status = 'diteruskan' then 'diproses'::status_laporan else status end
     where id = new.laporan_id;
  end if;
  return new;
end$$;

drop trigger if exists trg_penyelesaian_after_insert on public.penyelesaian;
create trigger trg_penyelesaian_after_insert after insert on public.penyelesaian
for each row execute function public.penyelesaian_after_insert();

-- ---------------------------------------------------------------------------
-- AUTH: buat profile otomatis dari metadata sign-up
-- metadata yang dikirim aplikasi: nama_lengkap, nik, role, jenis_kelamin,
-- tanggal_lahir, no_hp, alamat, desa_id, kecamatan_id, pekerjaan_id, opd_id, jabatan, nip
-- ---------------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare m jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
begin
  insert into public.profiles (
    id, role, nik, nip, nama_lengkap, jenis_kelamin, tanggal_lahir, no_hp, email,
    alamat, rt, rw, desa_id, kecamatan_id, pekerjaan_id, pekerjaan_lain,
    opd_id, jabatan, avatar_url
  ) values (
    new.id,
    coalesce((m->>'role')::app_role, 'masyarakat'),
    nullif(m->>'nik',''),
    nullif(m->>'nip',''),
    coalesce(nullif(m->>'nama_lengkap',''), split_part(new.email,'@',1)),
    nullif(m->>'jenis_kelamin','')::jenis_kelamin,
    nullif(m->>'tanggal_lahir','')::date,
    nullif(m->>'no_hp',''),
    new.email,
    nullif(m->>'alamat',''),
    nullif(m->>'rt',''),
    nullif(m->>'rw',''),
    nullif(m->>'desa_id','')::uuid,
    nullif(m->>'kecamatan_id','')::uuid,
    nullif(m->>'pekerjaan_id','')::uuid,
    nullif(m->>'pekerjaan_lain',''),
    nullif(m->>'opd_id','')::uuid,
    nullif(m->>'jabatan',''),
    nullif(m->>'avatar_url','')
  )
  on conflict (id) do nothing;
  return new;
end$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- RPC: cek NIK sebelum registrasi / login (dipanggil anon)
-- ---------------------------------------------------------------------------
create or replace function public.cek_nik_terdaftar(p_nik text)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where nik = p_nik);
$$;
grant execute on function public.cek_nik_terdaftar(text) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- RPC: fanout ucapan bupati ke penerima sesuai target
-- ---------------------------------------------------------------------------
create or replace function public.fanout_ucapan(p_ucapan_id uuid)
returns integer language plpgsql security definer set search_path = public as $$
declare t jsonb; n int;
begin
  if not public.is_super() then
    raise exception 'Hanya admin utama / bupati yang dapat mengirim ucapan';
  end if;

  select target into t from public.ucapan where id = p_ucapan_id;
  if t is null then raise exception 'Ucapan tidak ditemukan'; end if;

  insert into public.ucapan_penerima (ucapan_id, profile_id)
  select p_ucapan_id, p.id
  from public.profiles p
  where p.role = 'masyarakat'
    and p.is_active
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
         and extract(year from age(p.tanggal_lahir)) <= (t->>'usia_max')::int)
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
-- VIEW DASHBOARD
-- ---------------------------------------------------------------------------
create or replace view public.v_laporan_detail
with (security_invoker = true) as
select
  l.*,
  jl.nama            as jenis_nama,
  jl.icon_url        as jenis_icon,
  o.nama             as opd_nama,
  o.singkatan        as opd_singkatan,
  pel.nama_lengkap   as pelapor_nama,
  pel.nik            as pelapor_nik,
  pel.avatar_url     as pelapor_avatar,
  pel.no_hp          as pelapor_hp,
  pet.nama_lengkap   as petugas_nama,
  k.nama             as kecamatan_nama,
  d.nama             as desa_nama,
  (select count(*) from public.laporan_foto f where f.laporan_id = l.id)      as jumlah_foto,
  (select count(*) from public.laporan_tanggapan tg where tg.laporan_id = l.id) as jumlah_tanggapan,
  (select array_agg(t.opd_id) from public.laporan_opd_tag t where t.laporan_id = l.id) as opd_tag_ids
from public.laporan l
join public.jenis_laporan jl on jl.id = l.jenis_laporan_id
join public.opd o            on o.id  = l.opd_id
join public.profiles pel     on pel.id = l.pelapor_id
left join public.profiles pet on pet.id = l.petugas_id
left join public.kecamatan k on k.id = l.kecamatan_id
left join public.desa d      on d.id = l.desa_id;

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
  round(avg(l.rating) filter (where l.rating is not null), 2)        as rata_rating
from public.opd o
left join public.laporan l on l.opd_id = o.id and l.approved_kominfo
group by o.id, o.nama, o.singkatan;

create or replace view public.v_kinerja_petugas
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
left join public.laporan l on l.petugas_id = p.id
where p.role = 'pegawai_opd'
group by p.id, p.nama_lengkap, p.opd_id, o.nama;
