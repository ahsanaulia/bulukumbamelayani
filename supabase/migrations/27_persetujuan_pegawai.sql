-- ============================================================================
-- LAPOR BULUKUMBA — 27. Persetujuan pendaftaran mandiri pegawai OPD
-- (lanjutan migrasi 26). Dipanggil admin utama (KOMINFO) dari dashboard.
-- ============================================================================

create or replace function public.setujui_pegawai(
  p_user_id uuid,
  p_opd_id  uuid,
  p_jabatan text default null
)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin_utama() then
    raise exception 'Hanya admin utama yang dapat menyetujui pendaftaran pegawai';
  end if;
  if p_opd_id is null then
    raise exception 'OPD wajib dipilih';
  end if;

  update public.profiles
  set role = 'pegawai_opd',
      opd_id = p_opd_id,
      jabatan = coalesce(nullif(p_jabatan, ''), jabatan),
      status_pegawai = 'disetujui'
  where id = p_user_id
    and status_pegawai = 'menunggu';

  if not found then
    raise exception 'Permohonan tidak ditemukan atau sudah diproses';
  end if;
end$$;

grant execute on function public.setujui_pegawai(uuid, uuid, text) to authenticated;

create or replace function public.tolak_pegawai(p_user_id uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin_utama() then
    raise exception 'Hanya admin utama yang dapat menolak pendaftaran pegawai';
  end if;

  update public.profiles
  set status_pegawai = 'ditolak'
  where id = p_user_id
    and status_pegawai = 'menunggu';

  if not found then
    raise exception 'Permohonan tidak ditemukan atau sudah diproses';
  end if;
end$$;

grant execute on function public.tolak_pegawai(uuid) to authenticated;

select 'Migrasi 27 selesai.' as pesan;
