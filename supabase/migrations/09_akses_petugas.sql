-- ============================================================================
-- LAPOR BULUKUMBA — 09. PELAPOR BOLEH MELIHAT IDENTITAS PETUGAS
--
-- Aplikasi masyarakat menampilkan "siapa yang menyelesaikan" pada daftar
-- penyelesaian. Tanpa policy ini, embed profiles pada query penyelesaian
-- mengembalikan null karena warga hanya boleh membaca profilnya sendiri.
-- Aman dijalankan ulang.
-- ============================================================================

create or replace function public.petugas_laporan_saya(p_profile_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.laporan l
    where l.pelapor_id = auth.uid() and l.petugas_id = p_profile_id
  ) or exists (
    select 1
    from public.penyelesaian p
    join public.laporan l on l.id = p.laporan_id
    where l.pelapor_id = auth.uid() and p.petugas_id = p_profile_id
  );
$$;

drop policy if exists profiles_select_petugas on public.profiles;
create policy profiles_select_petugas on public.profiles
  for select to authenticated
  using (public.petugas_laporan_saya(profiles.id));

comment on function public.petugas_laporan_saya(uuid) is
  'True bila profil tersebut adalah petugas yang menangani/menyelesaikan salah satu laporan milik pengguna yang sedang login.';
