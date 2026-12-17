-- ============================================================================
-- LAPOR BULUKUMBA — 06. ROW LEVEL SECURITY
-- Ringkasan hak akses:
--   masyarakat  : laporan sendiri (CRUD terbatas), baca master/informasi/ucapan miliknya
--   pegawai_opd : laporan OPD-nya (utama + tag) yang sudah diapprove; buat penyelesaian
--   admin_opd   : idem + kelola pegawai & jenis laporan OPD-nya, ubah status
--   admin_utama : seluruh kabupaten + approve laporan + kelola OPD/user/rules
--   bupati      : sama luasnya dengan admin_utama tapi read-only
-- ============================================================================

alter table public.daerah            enable row level security;
alter table public.kecamatan         enable row level security;
alter table public.desa              enable row level security;
alter table public.pekerjaan         enable row level security;
alter table public.opd               enable row level security;
alter table public.jenis_laporan     enable row level security;
alter table public.profiles          enable row level security;
alter table public.laporan           enable row level security;
alter table public.laporan_foto      enable row level security;
alter table public.laporan_opd_tag   enable row level security;
alter table public.laporan_tanggapan enable row level security;
alter table public.laporan_riwayat   enable row level security;
alter table public.penyelesaian      enable row level security;
alter table public.penyelesaian_foto enable row level security;
alter table public.informasi         enable row level security;
alter table public.ucapan            enable row level security;
alter table public.ucapan_penerima   enable row level security;
alter table public.notifikasi        enable row level security;

-- ---------------------------------------------------------------------------
-- MASTER: dibaca semua yang login, ditulis admin utama
-- ---------------------------------------------------------------------------
do $$
declare t text;
begin
  -- Referensi publik: dibaca juga SEBELUM login (branding splash/login dan
  -- pilihan wilayah/pekerjaan pada form registrasi masyarakat).
  foreach t in array array['daerah','kecamatan','desa','pekerjaan'] loop
    execute format('drop policy if exists %1$s_select on public.%1$s', t);
    execute format('create policy %1$s_select on public.%1$s
                    for select to anon, authenticated using (true)', t);
    execute format('drop policy if exists %1$s_write on public.%1$s', t);
    execute format('create policy %1$s_write on public.%1$s for all to authenticated
                    using (public.is_admin_utama()) with check (public.is_admin_utama())', t);
  end loop;

  -- OPD hanya untuk pengguna yang sudah login.
  foreach t in array array['opd'] loop
    execute format('drop policy if exists %1$s_select on public.%1$s', t);
    execute format('create policy %1$s_select on public.%1$s for select to authenticated using (true)', t);
    execute format('drop policy if exists %1$s_write on public.%1$s', t);
    execute format('create policy %1$s_write on public.%1$s for all to authenticated
                    using (public.is_admin_utama()) with check (public.is_admin_utama())', t);
  end loop;
end$$;

-- jenis laporan: dibaca semua; ditulis admin utama, atau admin OPD untuk OPD-nya sendiri
drop policy if exists jenis_laporan_select on public.jenis_laporan;
create policy jenis_laporan_select on public.jenis_laporan
  for select to authenticated using (true);

drop policy if exists jenis_laporan_write on public.jenis_laporan;
create policy jenis_laporan_write on public.jenis_laporan
  for all to authenticated
  using (public.is_admin_utama() or (public.is_admin_opd() and opd_id = public.auth_opd_id()))
  with check (public.is_admin_utama() or (public.is_admin_opd() and opd_id = public.auth_opd_id()));

-- ---------------------------------------------------------------------------
-- PROFILES
-- ---------------------------------------------------------------------------
drop policy if exists profiles_select_self on public.profiles;
create policy profiles_select_self on public.profiles
  for select to authenticated using (id = auth.uid());

drop policy if exists profiles_select_super on public.profiles;
create policy profiles_select_super on public.profiles
  for select to authenticated using (public.is_super());

-- admin & pegawai OPD melihat rekan satu OPD; admin OPD juga melihat pelapor laporan OPD-nya
drop policy if exists profiles_select_opd on public.profiles;
create policy profiles_select_opd on public.profiles
  for select to authenticated
  using (
    (public.auth_opd_id() is not null and opd_id = public.auth_opd_id())
    or public.pelapor_di_opd_saya(profiles.id)
  );

drop policy if exists profiles_update_self on public.profiles;
create policy profiles_update_self on public.profiles
  for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid() and role = public.auth_role());   -- tidak boleh menaikkan role sendiri

drop policy if exists profiles_insert_self on public.profiles;
create policy profiles_insert_self on public.profiles
  for insert to authenticated with check (id = auth.uid());

-- admin utama: kelola semua user & role
drop policy if exists profiles_admin_all on public.profiles;
create policy profiles_admin_all on public.profiles
  for all to authenticated
  using (public.is_admin_utama()) with check (public.is_admin_utama());

-- admin OPD: kelola pegawai di OPD-nya saja
drop policy if exists profiles_admin_opd on public.profiles;
create policy profiles_admin_opd on public.profiles
  for all to authenticated
  using (public.is_admin_opd() and opd_id = public.auth_opd_id() and role = 'pegawai_opd')
  with check (public.is_admin_opd() and opd_id = public.auth_opd_id() and role = 'pegawai_opd');

-- ---------------------------------------------------------------------------
-- LAPORAN
-- ---------------------------------------------------------------------------
drop policy if exists laporan_select_pelapor on public.laporan;
create policy laporan_select_pelapor on public.laporan
  for select to authenticated using (pelapor_id = auth.uid());

drop policy if exists laporan_select_super on public.laporan;
create policy laporan_select_super on public.laporan
  for select to authenticated using (public.is_super());

-- OPD hanya melihat laporan yang SUDAH diapprove KOMINFO
drop policy if exists laporan_select_opd on public.laporan;
create policy laporan_select_opd on public.laporan
  for select to authenticated
  using (
    public.auth_opd_id() is not null
    and approved_kominfo = true
    and (opd_id = public.auth_opd_id() or public.opd_ditag(laporan.id))
  );

drop policy if exists laporan_insert_masyarakat on public.laporan;
create policy laporan_insert_masyarakat on public.laporan
  for insert to authenticated with check (pelapor_id = auth.uid());

-- pelapor boleh mengedit/membatalkan selama belum diverifikasi
drop policy if exists laporan_update_pelapor on public.laporan;
create policy laporan_update_pelapor on public.laporan
  for update to authenticated
  using (pelapor_id = auth.uid() and status = 'menunggu_verifikasi')
  with check (pelapor_id = auth.uid());

-- pelapor memberi rating setelah selesai
drop policy if exists laporan_rating_pelapor on public.laporan;
create policy laporan_rating_pelapor on public.laporan
  for update to authenticated
  using (pelapor_id = auth.uid() and status = 'selesai')
  with check (pelapor_id = auth.uid() and status = 'selesai');

-- admin utama: approve / tolak / alihkan OPD / apapun
drop policy if exists laporan_all_admin_utama on public.laporan;
create policy laporan_all_admin_utama on public.laporan
  for all to authenticated
  using (public.is_admin_utama()) with check (public.is_admin_utama());

-- admin OPD: ubah status & tugaskan petugas untuk laporan OPD-nya
drop policy if exists laporan_update_admin_opd on public.laporan;
create policy laporan_update_admin_opd on public.laporan
  for update to authenticated
  using (public.is_admin_opd() and approved_kominfo
         and (opd_id = public.auth_opd_id() or public.opd_ditag(laporan.id)))
  with check (public.is_admin_opd());

-- pegawai OPD: hanya boleh memperbarui laporan yang ditugaskan kepadanya
drop policy if exists laporan_update_pegawai on public.laporan;
create policy laporan_update_pegawai on public.laporan
  for update to authenticated
  using (petugas_id = auth.uid()) with check (petugas_id = auth.uid());

-- ---------------------------------------------------------------------------
-- FOTO LAPORAN — mengikuti hak akses laporan induknya
-- ---------------------------------------------------------------------------
drop policy if exists laporan_foto_select on public.laporan_foto;
create policy laporan_foto_select on public.laporan_foto
  for select to authenticated
  using (public.bisa_lihat_laporan(laporan_id));

drop policy if exists laporan_foto_insert on public.laporan_foto;
create policy laporan_foto_insert on public.laporan_foto
  for insert to authenticated
  with check (public.saya_pelapor(laporan_id));

drop policy if exists laporan_foto_admin on public.laporan_foto;
create policy laporan_foto_admin on public.laporan_foto
  for all to authenticated
  using (public.is_admin_utama()) with check (public.is_admin_utama());

-- ---------------------------------------------------------------------------
-- TAG OPD
-- ---------------------------------------------------------------------------
drop policy if exists tag_select on public.laporan_opd_tag;
create policy tag_select on public.laporan_opd_tag
  for select to authenticated
  using (public.bisa_lihat_laporan(laporan_id));

drop policy if exists tag_insert on public.laporan_opd_tag;
create policy tag_insert on public.laporan_opd_tag
  for insert to authenticated
  with check (
    public.saya_pelapor(laporan_id)
    or public.is_admin_utama()
    or (public.is_admin_opd() and public.laporan_milik_opd(laporan_id))
  );

drop policy if exists tag_delete on public.laporan_opd_tag;
create policy tag_delete on public.laporan_opd_tag
  for delete to authenticated
  using (public.is_admin_utama() or public.saya_pelapor_belum_verifikasi(laporan_id));

-- ---------------------------------------------------------------------------
-- TANGGAPAN
-- ---------------------------------------------------------------------------
drop policy if exists tanggapan_select on public.laporan_tanggapan;
create policy tanggapan_select on public.laporan_tanggapan
  for select to authenticated
  using (
    public.bisa_lihat_laporan(laporan_id)
    and (not is_internal or public.auth_opd_id() is not null or public.is_super())
  );

drop policy if exists tanggapan_insert on public.laporan_tanggapan;
create policy tanggapan_insert on public.laporan_tanggapan
  for insert to authenticated
  with check (user_id = auth.uid() and public.bisa_lihat_laporan(laporan_id));

drop policy if exists tanggapan_update_own on public.laporan_tanggapan;
create policy tanggapan_update_own on public.laporan_tanggapan
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists tanggapan_delete on public.laporan_tanggapan;
create policy tanggapan_delete on public.laporan_tanggapan
  for delete to authenticated using (user_id = auth.uid() or public.is_admin_utama());

-- ---------------------------------------------------------------------------
-- RIWAYAT (baca saja; ditulis oleh trigger security definer)
-- ---------------------------------------------------------------------------
drop policy if exists riwayat_select on public.laporan_riwayat;
create policy riwayat_select on public.laporan_riwayat
  for select to authenticated
  using (public.bisa_lihat_laporan(laporan_id));

-- ---------------------------------------------------------------------------
-- PENYELESAIAN
-- ---------------------------------------------------------------------------
drop policy if exists penyelesaian_select on public.penyelesaian;
create policy penyelesaian_select on public.penyelesaian
  for select to authenticated
  using (public.bisa_lihat_laporan(laporan_id));

drop policy if exists penyelesaian_insert_pegawai on public.penyelesaian;
create policy penyelesaian_insert_pegawai on public.penyelesaian
  for insert to authenticated
  with check (
    petugas_id = auth.uid()
    and opd_id = public.auth_opd_id()
    and (public.saya_petugas(laporan_id)
         or (public.is_admin_opd() and public.laporan_milik_opd(laporan_id)))
  );

drop policy if exists penyelesaian_update_pegawai on public.penyelesaian;
create policy penyelesaian_update_pegawai on public.penyelesaian
  for update to authenticated
  using (petugas_id = auth.uid() or public.is_admin_utama()
         or (public.is_admin_opd() and opd_id = public.auth_opd_id()))
  with check (true);

drop policy if exists penyelesaian_foto_select on public.penyelesaian_foto;
create policy penyelesaian_foto_select on public.penyelesaian_foto
  for select to authenticated
  using (public.bisa_lihat_penyelesaian(penyelesaian_id));

drop policy if exists penyelesaian_foto_insert on public.penyelesaian_foto;
create policy penyelesaian_foto_insert on public.penyelesaian_foto
  for insert to authenticated
  with check (public.saya_petugas_penyelesaian(penyelesaian_id));

-- ---------------------------------------------------------------------------
-- INFORMASI
-- ---------------------------------------------------------------------------
drop policy if exists informasi_select on public.informasi;
create policy informasi_select on public.informasi
  for select to authenticated
  using (is_published or public.is_super() or (public.auth_opd_id() is not null and opd_id = public.auth_opd_id()));

drop policy if exists informasi_write on public.informasi;
create policy informasi_write on public.informasi
  for all to authenticated
  using (public.is_admin_utama() or (public.is_admin_opd() and opd_id = public.auth_opd_id()))
  with check (public.is_admin_utama() or (public.is_admin_opd() and opd_id = public.auth_opd_id()));

-- ---------------------------------------------------------------------------
-- UCAPAN BUPATI
-- ---------------------------------------------------------------------------
drop policy if exists ucapan_select on public.ucapan;
create policy ucapan_select on public.ucapan
  for select to authenticated
  using (
    public.is_super()
    or exists (select 1 from public.ucapan_penerima up
               where up.ucapan_id = ucapan.id and up.profile_id = auth.uid())
  );

drop policy if exists ucapan_write on public.ucapan;
create policy ucapan_write on public.ucapan
  for all to authenticated
  using (public.is_admin_utama()) with check (public.is_admin_utama());

drop policy if exists ucapan_penerima_select on public.ucapan_penerima;
create policy ucapan_penerima_select on public.ucapan_penerima
  for select to authenticated using (profile_id = auth.uid() or public.is_super());

drop policy if exists ucapan_penerima_update on public.ucapan_penerima;
create policy ucapan_penerima_update on public.ucapan_penerima
  for update to authenticated using (profile_id = auth.uid()) with check (profile_id = auth.uid());

-- ---------------------------------------------------------------------------
-- NOTIFIKASI
-- ---------------------------------------------------------------------------
drop policy if exists notifikasi_select on public.notifikasi;
create policy notifikasi_select on public.notifikasi
  for select to authenticated using (profile_id = auth.uid());

drop policy if exists notifikasi_update on public.notifikasi;
create policy notifikasi_update on public.notifikasi
  for update to authenticated using (profile_id = auth.uid()) with check (profile_id = auth.uid());

drop policy if exists notifikasi_delete on public.notifikasi;
create policy notifikasi_delete on public.notifikasi
  for delete to authenticated using (profile_id = auth.uid());
