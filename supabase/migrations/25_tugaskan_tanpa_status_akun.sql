-- ============================================================================
-- LAPOR BULUKUMBA — 25. Penugasan pegawai tidak lagi disyaratkan is_active
--
-- Sebelumnya daftar pegawai pada panel "Penugasan pegawai" (dasbor OPD) dan
-- validasi RPC tugaskan_petugas() hanya mengizinkan pegawai dengan
-- is_active = true. Andi meminta syarat ini dihapus: admin OPD boleh
-- menugaskan pegawai apa pun yang terdaftar pada OPD-nya, aktif atau tidak
-- — pegawai tetap akan melihat tugasnya begitu mereka masuk ke aplikasi.
-- ============================================================================

create or replace function public.tugaskan_petugas(
  p_laporan_id  uuid,
  p_petugas_ids uuid[]
) returns void language plpgsql security definer set search_path = public as $$
declare v_opd uuid; v_ketua uuid; v_id uuid; i int := 0;
begin
  if not public.is_admin_opd() then
    raise exception 'Hanya admin OPD yang dapat menugaskan pegawai';
  end if;
  if p_petugas_ids is null or array_length(p_petugas_ids, 1) is null then
    raise exception 'Pilih minimal satu pegawai';
  end if;

  select opd_id into v_opd from public.laporan where id = p_laporan_id;
  if v_opd is null or v_opd <> public.auth_opd_id() then
    raise exception 'Aduan ini bukan urusan OPD Anda';
  end if;

  if exists (
    select 1 from unnest(p_petugas_ids) x(id)
    left join public.profiles p on p.id = x.id
    where p.id is null or p.opd_id <> v_opd
       or p.role not in ('pegawai_opd','admin_opd')
  ) then
    raise exception 'Ada pegawai yang tidak terdaftar pada OPD Anda';
  end if;

  v_ketua := p_petugas_ids[1];

  delete from public.laporan_petugas
   where laporan_id = p_laporan_id and petugas_id <> all (p_petugas_ids);

  foreach v_id in array p_petugas_ids loop
    i := i + 1;
    insert into public.laporan_petugas(laporan_id, petugas_id, peran, ditugaskan_oleh)
    values (p_laporan_id, v_id,
            case when i = 1 then 'ketua' else 'anggota' end, auth.uid())
    on conflict (laporan_id, petugas_id)
      do update set peran = excluded.peran;
  end loop;

  update public.laporan
     set petugas_id        = v_ketua,
         assigned_by       = auth.uid(),
         assigned_at       = coalesce(assigned_at, now()),
         cara_penyelesaian = 'lapangan',
         alasan_penangguhan = null,
         status            = case when status in ('diteruskan','ditangguhkan')
                                  then 'dikerjakan'::status_laporan else status end
   where id = p_laporan_id;
end$$;

select 'Migrasi 25 selesai.' as pesan;
