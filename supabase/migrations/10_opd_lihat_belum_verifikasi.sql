-- ============================================================================
-- LAPOR BULUKUMBA — 10. OPD MELIHAT LAPORAN SEJAK MASUK
--
-- Perubahan kebijakan: semua laporan langsung tampil di dashboard OPD
-- penanggung jawab (dan OPD yang di-tag) sejak dikirim warga, dengan
-- penanda "sudah/belum diverifikasi KOMINFO".
--
-- Yang TETAP dijaga: OPD baru boleh MENGUBAH laporan (menugaskan petugas,
-- mengubah status) setelah approved_kominfo = true. Verifikasi KOMINFO
-- berubah dari penghalang penglihatan menjadi gerbang tindakan.
-- Aman dijalankan ulang.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. Hak BACA laporan untuk tabel anak (foto, tanggapan, riwayat, dll)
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

-- ---------------------------------------------------------------------------
-- 2. OPD melihat laporannya sejak masuk (tanpa syarat approved_kominfo)
-- ---------------------------------------------------------------------------
drop policy if exists laporan_select_opd on public.laporan;
create policy laporan_select_opd on public.laporan
  for select to authenticated
  using (
    public.auth_opd_id() is not null
    and (opd_id = public.auth_opd_id() or public.opd_ditag(laporan.id))
  );

-- ---------------------------------------------------------------------------
-- 3. Tindakan admin OPD tetap menunggu verifikasi KOMINFO
-- ---------------------------------------------------------------------------
drop policy if exists laporan_update_admin_opd on public.laporan;
create policy laporan_update_admin_opd on public.laporan
  for update to authenticated
  using (public.is_admin_opd() and approved_kominfo
         and (opd_id = public.auth_opd_id() or public.opd_ditag(laporan.id)))
  with check (public.is_admin_opd());

comment on policy laporan_select_opd on public.laporan is
  'OPD melihat laporan miliknya (utama maupun tag) sejak dikirim warga; kolom approved_kominfo dipakai sebagai penanda status di dashboard.';
