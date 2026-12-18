-- ============================================================================
-- LAPOR BULUKUMBA — 26. Pendaftaran mandiri pegawai OPD (via Google), menunggu
-- persetujuan admin sebelum role naik dari 'masyarakat' ke 'petugas'.
--
-- PENTING: RPC ini TIDAK mengubah role. Ia hanya menandai permohonan supaya
-- siapa pun yang mendaftar lewat tombol "Daftar sebagai Pegawai" tidak
-- langsung dapat akses dashboard/data pemerintah -- harus disetujui admin
-- dulu (lewat Table Editor Supabase untuk sementara, sampai layar persetujuan
-- dibuat).
-- ============================================================================

alter table public.profiles
  add column if not exists status_pegawai text
    check (status_pegawai in ('menunggu','disetujui','ditolak'));

create or replace function public.ajukan_sebagai_pegawai()
returns void language plpgsql security definer set search_path = public as $$
begin
  update public.profiles
  set status_pegawai = 'menunggu'
  where id = auth.uid()
    and role = 'masyarakat'
    and status_pegawai is null;
end$$;

grant execute on function public.ajukan_sebagai_pegawai() to authenticated;

-- Dipanggil admin (lewat Table Editor / SQL Editor untuk sementara) saat
-- menyetujui: update role='petugas', opd_id=<pilih>, status_pegawai='disetujui'
-- where id = '<uuid pemohon>';

select 'Migrasi 26 selesai.' as pesan;
