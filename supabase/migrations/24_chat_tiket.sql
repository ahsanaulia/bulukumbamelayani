-- ============================================================================
-- LAPOR BULUKUMBA — 24. Chat berdasarkan tiket laporan (warga)
--
-- 1. v_percakapan diperluas dengan info tiket (judul, nomor, status) untuk
--    jalur opd_warga/petugas_warga — dipakai daftar chat warga yang
--    dikelompokkan per aduan, bukan cuma satu utas Kominfo.
-- 2. Begitu status laporan berpindah ke 'selesai', percakapan opd_warga dan
--    petugas_warga milik laporan itu DIHAPUS (pesan ikut terhapus lewat
--    cascade yang sudah ada) — sesuai permintaan: chat tiket selesai tidak
--    perlu disimpan, dan tidak muncul lagi di daftar.
-- ============================================================================

create or replace view public.v_percakapan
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
  (select count(*) from public.pesan m where m.percakapan_id = c.id) as jumlah_pesan,
  l.judul       as laporan_judul,
  l.nomor_tiket as laporan_nomor_tiket,
  l.status      as laporan_status
from public.percakapan c
left join public.profiles w on w.id = c.warga_id
left join public.opd o      on o.id = c.opd_id
left join public.laporan l  on l.id = c.laporan_id;

grant select on public.v_percakapan to authenticated;

-- ---------------------------------------------------------------------------
-- Hapus chat tiket begitu statusnya selesai.
-- ---------------------------------------------------------------------------
create or replace function public.laporan_selesai_hapus_chat()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'selesai' and (old.status is distinct from 'selesai') then
    delete from public.percakapan where laporan_id = new.id;
  end if;
  return new;
end$$;

drop trigger if exists trg_laporan_selesai_hapus_chat on public.laporan;
create trigger trg_laporan_selesai_hapus_chat after update on public.laporan
for each row execute function public.laporan_selesai_hapus_chat();

notify pgrst, 'reload schema';

select 'Migrasi 24 selesai.' as pesan;
