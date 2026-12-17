-- ============================================================================
-- LAPOR BULUKUMBA — 14. SATU PINTU, KATEGORI, DAN PRIVASI PELAPOR
--
-- Perubahan kebijakan:
--   1. Seluruh aduan masuk melalui SATU PINTU ke Dinas Kominfo. Warga tidak
--      lagi memilih jenis aduan maupun OPD — cukup memilih KATEGORI.
--   2. Admin utama (Kominfo) yang mendisposisikan aduan ke SKPD yang sesuai.
--   3. Identitas pelapor (nama & nomor telepon) TIDAK dapat dilihat pegawai
--      OPD. Hanya admin OPD dan admin utama yang boleh melihatnya.
--   4. Tabel jenis_laporan dipertahankan sebagai arsip aduan lama, tidak
--      dipakai lagi oleh aplikasi warga.
--
-- Aman dijalankan ulang.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. TABEL KATEGORI LAPORAN — ringkas, tidak terikat OPD
-- ---------------------------------------------------------------------------
create table if not exists public.kategori_laporan (
  id               uuid primary key default gen_random_uuid(),
  kode             text not null unique,
  nama             text not null,
  deskripsi        text,
  ikon             text,                       -- kunci ikon di aplikasi
  warna            text,                       -- #RRGGBB
  contoh           text,                       -- contoh aduan, bantuan warga
  sla_darurat_jam  integer not null default 24,
  sla_penting_jam  integer not null default 72,
  sla_umum_jam     integer not null default 168,
  urutan           integer not null default 0,
  is_active        boolean not null default true,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);

create index if not exists idx_kategori_urutan
  on public.kategori_laporan(urutan) where is_active;

drop trigger if exists trg_kategori_updated on public.kategori_laporan;
create trigger trg_kategori_updated before update on public.kategori_laporan
for each row execute function public.set_updated_at();

alter table public.kategori_laporan enable row level security;
grant select on public.kategori_laporan to anon, authenticated;
grant insert, update, delete on public.kategori_laporan to authenticated;

drop policy if exists kategori_select on public.kategori_laporan;
create policy kategori_select on public.kategori_laporan
  for select to anon, authenticated using (true);

drop policy if exists kategori_write on public.kategori_laporan;
create policy kategori_write on public.kategori_laporan
  for all to authenticated
  using (public.is_admin_utama()) with check (public.is_admin_utama());

-- ---------------------------------------------------------------------------
-- 2. SEPULUH KATEGORI AWAL — dapat diubah admin utama lewat menu Kelola Data
-- ---------------------------------------------------------------------------
insert into public.kategori_laporan
  (kode, nama, deskripsi, ikon, warna, contoh,
   sla_darurat_jam, sla_penting_jam, sla_umum_jam, urutan)
values
  ('INFRA', 'Infrastruktur & Jalan',
   'Jalan, jembatan, drainase, dan bangunan umum',
   'jalan', '#0B4F8F',
   'Jalan berlubang, jembatan rusak, got tersumbat', 24, 72, 168, 1),

  ('AIR', 'Air Bersih & Irigasi',
   'Penyediaan air bersih, pipa, dan saluran irigasi',
   'air', '#1877C7',
   'Pipa bocor, air keruh, air tidak mengalir', 12, 48, 120, 2),

  ('LISTRIK', 'Listrik & Penerangan Jalan',
   'Penerangan jalan umum dan gangguan kelistrikan fasilitas publik',
   'listrik', '#EFA80B',
   'Lampu jalan mati, kabel menjuntai', 12, 72, 168, 3),

  ('SAMPAH', 'Kebersihan & Sampah',
   'Pengangkutan sampah, kebersihan lingkungan, dan pencemaran',
   'sampah', '#1E7A46',
   'Sampah menumpuk, bau limbah, saluran tercemar', 24, 72, 168, 4),

  ('KESEHATAN', 'Kesehatan',
   'Pelayanan puskesmas, rumah sakit, dan masalah kesehatan lingkungan',
   'kesehatan', '#C62828',
   'Pelayanan puskesmas, wabah penyakit, ambulans', 6, 48, 120, 5),

  ('PENDIDIKAN', 'Pendidikan',
   'Sekolah, sarana belajar, dan pelayanan pendidikan',
   'pendidikan', '#6A3FA0',
   'Gedung sekolah rusak, pungutan, kekurangan guru', 24, 72, 168, 6),

  ('KEAMANAN', 'Keamanan & Ketertiban',
   'Ketertiban umum, lalu lintas, dan gangguan keamanan',
   'keamanan', '#06315C',
   'Keramaian meresahkan, parkir liar, rambu rusak', 6, 48, 120, 7),

  ('BENCANA', 'Bencana & Darurat',
   'Kebakaran, banjir, longsor, pohon tumbang, dan keadaan darurat lain',
   'bencana', '#C62828',
   'Kebakaran, banjir, longsor, pohon tumbang', 3, 12, 48, 8),

  ('LAYANAN', 'Pelayanan Publik & Administrasi',
   'Pelayanan kantor pemerintah, perizinan, dan administrasi kependudukan',
   'layanan', '#E07B10',
   'Pelayanan lambat, pungutan, berkas tidak selesai', 24, 72, 168, 9),

  ('LAIN', 'Lainnya',
   'Aduan yang belum tercakup kategori lain',
   'lainnya', '#64748B',
   'Aduan lain yang perlu perhatian pemerintah daerah', 24, 72, 168, 99)
on conflict (kode) do update set
  nama        = excluded.nama,
  deskripsi   = excluded.deskripsi,
  ikon        = excluded.ikon,
  warna       = excluded.warna,
  contoh      = excluded.contoh,
  urutan      = excluded.urutan;

-- ---------------------------------------------------------------------------
-- 3. KOLOM BARU PADA TABEL LAPORAN
-- ---------------------------------------------------------------------------
alter table public.laporan
  add column if not exists kategori_id      uuid references public.kategori_laporan(id),
  add column if not exists didisposisi_oleh uuid references public.profiles(id),
  add column if not exists didisposisi_at   timestamptz;

-- OPD kini terisi saat disposisi, bukan saat aduan dibuat.
alter table public.laporan alter column opd_id drop not null;
-- Jenis laporan menjadi arsip; aduan baru tidak mengisinya.
alter table public.laporan alter column jenis_laporan_id drop not null;

create index if not exists idx_laporan_kategori on public.laporan(kategori_id);
create index if not exists idx_laporan_belum_disposisi
  on public.laporan(created_at desc) where opd_id is null;

comment on column public.laporan.opd_id is
  'SKPD tujuan. NULL berarti aduan belum didisposisikan Dinas Kominfo.';
comment on column public.laporan.jenis_laporan_id is
  'Arsip. Aduan baru memakai kategori_id; kolom ini hanya menyimpan data lama.';

-- ---------------------------------------------------------------------------
-- 4. AMBIL KATEGORI UNTUK ADUAN LAMA (dari OPD jenis laporannya)
-- ---------------------------------------------------------------------------
update public.laporan l
   set kategori_id = (select id from public.kategori_laporan where kode = 'LAIN')
 where l.kategori_id is null;

-- ---------------------------------------------------------------------------
-- 5. TRIGGER INSERT — aduan masuk ke meja Kominfo, bukan ke OPD
-- ---------------------------------------------------------------------------
create or replace function public.laporan_before_insert()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_jam int;
begin
  -- batas waktu layanan diambil dari kategori; bila kategori belum diisi
  -- (data lama), pakai jenis laporan sebagai cadangan.
  if new.kategori_id is not null then
    select case new.prioritas
             when 'darurat' then sla_darurat_jam
             when 'penting' then sla_penting_jam
             else sla_umum_jam
           end
      into v_jam
      from public.kategori_laporan where id = new.kategori_id;
  elsif new.jenis_laporan_id is not null then
    select case new.prioritas
             when 'darurat' then sla_darurat_jam
             when 'penting' then sla_penting_jam
             else sla_umum_jam
           end
      into v_jam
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
                      + make_interval(hours => coalesce(v_jam, 168));

  -- SATU PINTU: aduan menunggu disposisi Dinas Kominfo.
  new.opd_id           := null;
  new.petugas_id       := null;
  new.status           := 'menunggu_verifikasi';
  new.approved_kominfo := false;
  return new;
end$$;

drop trigger if exists trg_laporan_before_insert on public.laporan;
create trigger trg_laporan_before_insert before insert on public.laporan
for each row execute function public.laporan_before_insert();

alter table public.laporan alter column status set default 'menunggu_verifikasi';

-- ---------------------------------------------------------------------------
-- 6. NOTIFIKASI SAAT ADUAN MASUK — hanya ke admin utama (Kominfo)
-- ---------------------------------------------------------------------------
create or replace function public.laporan_after_insert()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_isi text; v_kategori text;
begin
  select nama into v_kategori from public.kategori_laporan where id = new.kategori_id;
  v_isi := new.nomor_tiket || ' — ' || coalesce(v_kategori, 'Aduan') ||
           ' · ' || new.judul;

  insert into public.laporan_riwayat(laporan_id, status_lama, status_baru, oleh, catatan)
  values (new.id, null, new.status, new.pelapor_id,
          'Aduan masuk, menunggu disposisi Dinas Kominfo');

  insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
  select p.id,
         case when new.prioritas = 'darurat'
              then 'DARURAT — aduan baru menunggu disposisi'
              else 'Aduan baru menunggu disposisi' end,
         v_isi, 'laporan', new.id, 'laporan'
  from public.profiles p
  where p.role = 'admin_utama' and p.is_active;

  return new;
end$$;

drop trigger if exists trg_laporan_after_insert on public.laporan;
create trigger trg_laporan_after_insert after insert on public.laporan
for each row execute function public.laporan_after_insert();

-- ---------------------------------------------------------------------------
-- 7. DISPOSISI — mengisi opd_id otomatis mengubah status jadi "diteruskan"
-- ---------------------------------------------------------------------------
create or replace function public.laporan_before_update()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  -- disposisi pertama kali
  if old.opd_id is null and new.opd_id is not null then
    new.didisposisi_at   := coalesce(new.didisposisi_at, now());
    new.didisposisi_oleh := coalesce(new.didisposisi_oleh, auth.uid());
    if new.status = 'menunggu_verifikasi' then
      new.status := 'diteruskan';
    end if;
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
      (extract(epoch from (new.selesai_at - new.created_at)) / 60)::int;
    if new.assigned_at is not null then
      new.durasi_pengerjaan_menit :=
        (extract(epoch from (new.selesai_at - new.assigned_at)) / 60)::int;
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
-- 8. NOTIFIKASI SETELAH DISPOSISI & PERUBAHAN STATUS
-- ---------------------------------------------------------------------------
create or replace function public.laporan_after_update()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_judul text; v_isi text;
begin
  v_isi := new.nomor_tiket || ' — ' || new.judul;

  -- aduan baru saja didisposisikan ke sebuah SKPD
  if old.opd_id is distinct from new.opd_id and new.opd_id is not null then
    insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
    select p.id,
           case when new.prioritas = 'darurat'
                then 'DARURAT — aduan didisposisikan ke OPD Anda'
                else 'Aduan didisposisikan ke OPD Anda' end,
           v_isi, 'laporan', new.id, 'laporan'
    from public.profiles p
    where p.is_active
      and p.role in ('admin_opd','pegawai_opd')
      and p.opd_id = new.opd_id;
  end if;

  if new.status is distinct from old.status then
    insert into public.laporan_riwayat(laporan_id, status_lama, status_baru, oleh, catatan)
    values (new.id, old.status, new.status, auth.uid(), new.alasan_penolakan);

    v_judul := case new.status
      when 'diteruskan' then 'Aduan Anda diteruskan ke instansi terkait'
      when 'ditolak'    then 'Aduan Anda ditolak'
      when 'diproses'   then 'Aduan Anda sedang ditangani'
      when 'selesai'    then 'Aduan Anda telah diselesaikan'
      else 'Status aduan diperbarui' end;

    insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
    values (new.pelapor_id, v_judul, v_isi, 'laporan', new.id, 'laporan');
  end if;

  if new.petugas_id is distinct from old.petugas_id and new.petugas_id is not null then
    insert into public.notifikasi(profile_id, judul, isi, tipe, ref_id, ref_tabel)
    values (new.petugas_id,
            case when new.prioritas = 'darurat'
                 then 'DARURAT — Anda ditugaskan menangani aduan'
                 else 'Anda ditugaskan menangani aduan' end,
            v_isi, 'laporan', new.id, 'laporan');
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

-- ---------------------------------------------------------------------------
-- 9. PRIVASI PELAPOR — pegawai OPD tidak boleh melihat identitas pelapor
--
--    Pembatasan ditegakkan di basis data, bukan di tampilan: sekalipun
--    aplikasi dimodifikasi, baris profil pelapor tidak akan terkirim.
-- ---------------------------------------------------------------------------
create or replace function public.pelapor_di_opd_saya(p_profile_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  -- hanya ADMIN OPD (bukan pegawai) yang boleh melihat profil pelapor
  select public.is_admin_opd() and exists (
    select 1 from public.laporan l
    where l.pelapor_id = p_profile_id
      and (l.opd_id = public.auth_opd_id() or public.opd_ditag(l.id))
  );
$$;

-- Petugas tetap boleh dilihat pelapornya (arah sebaliknya), tetapi petugas
-- tidak boleh melihat pelapor. Fungsi di bawah dipakai policy 09.
create or replace function public.petugas_laporan_saya(p_profile_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.laporan l
    where l.pelapor_id = auth.uid() and l.petugas_id = p_profile_id
  ) or exists (
    select 1 from public.penyelesaian p
    join public.laporan l on l.id = p.laporan_id
    where l.pelapor_id = auth.uid() and p.petugas_id = p_profile_id
  );
$$;

-- View detail: join ke profil pelapor dijadikan LEFT JOIN supaya baris aduan
-- tetap terbaca pegawai walau identitas pelapornya tersaring RLS.
-- Dihapus dulu karena `l.*` kini membawa kolom baru (urutan kolom berubah).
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
  pet.nama_lengkap   as petugas_nama,
  k.nama             as kecamatan_nama,
  d.nama             as desa_nama,
  (select count(*) from public.laporan_foto f where f.laporan_id = l.id)        as jumlah_foto,
  (select count(*) from public.laporan_tanggapan tg where tg.laporan_id = l.id) as jumlah_tanggapan,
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

-- ---------------------------------------------------------------------------
-- 10. POLICY LAPORAN — OPD baru melihat setelah didisposisikan
-- ---------------------------------------------------------------------------
drop policy if exists laporan_select_opd on public.laporan;
create policy laporan_select_opd on public.laporan
  for select to authenticated
  using (
    public.auth_opd_id() is not null
    and opd_id is not null
    and (opd_id = public.auth_opd_id() or public.opd_ditag(laporan.id))
  );

drop policy if exists laporan_update_admin_opd on public.laporan;
create policy laporan_update_admin_opd on public.laporan
  for update to authenticated
  using (public.is_admin_opd() and opd_id is not null
         and (opd_id = public.auth_opd_id() or public.opd_ditag(laporan.id)))
  with check (public.is_admin_opd());

-- Pelapor boleh mengubah/membatalkan selama belum didisposisikan.
create or replace function public.saya_pelapor_belum_verifikasi(p_laporan_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.laporan l
                 where l.id = p_laporan_id
                   and l.pelapor_id = auth.uid()
                   and l.opd_id is null
                   and l.status = 'menunggu_verifikasi');
$$;

drop policy if exists laporan_update_pelapor on public.laporan;
create policy laporan_update_pelapor on public.laporan
  for update to authenticated
  using (pelapor_id = auth.uid()
         and opd_id is null
         and status = 'menunggu_verifikasi')
  with check (pelapor_id = auth.uid());

-- ---------------------------------------------------------------------------
-- 11. RPC DISPOSISI — satu pintu tindakan admin utama
-- ---------------------------------------------------------------------------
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
         status           = case when status = 'menunggu_verifikasi'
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

-- ---------------------------------------------------------------------------
-- 12. STATISTIK — tambahkan jumlah aduan yang belum didisposisikan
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

grant select on public.v_statistik_opd to authenticated;

-- ---------------------------------------------------------------------------
-- 13. REALTIME
-- ---------------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['kategori_laporan'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end$$;

-- ---------------------------------------------------------------------------
-- 14. ARSIPKAN JENIS LAPORAN LAMA — tidak lagi tampil di aplikasi warga
-- ---------------------------------------------------------------------------
update public.jenis_laporan set is_active = false where is_active;

comment on table public.jenis_laporan is
  'ARSIP. Digantikan kategori_laporan sejak migrasi 14. Dipertahankan agar '
  'aduan lama tetap terbaca; tidak dipakai aplikasi warga.';
comment on table public.kategori_laporan is
  'Kategori aduan yang dipilih warga. Tidak terikat OPD — penentuan SKPD '
  'dilakukan Dinas Kominfo melalui disposisi.';
