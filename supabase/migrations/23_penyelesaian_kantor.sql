-- ============================================================================
-- LAPOR BULUKUMBA — 23. Penyelesaian di kantor memakai tabel `penyelesaian`
--
-- Sebelumnya RPC penyelesaian_di_kantor() hanya mengubah status laporan,
-- tanpa bukti (foto/dokumen) maupun deskripsi. Sekarang admin OPD mengirim
-- lewat jalur yang sama dengan pegawai lapangan (insert ke `penyelesaian` +
-- `penyelesaian_foto`, RLS sudah mengizinkan admin OPD atas aduan OPD-nya),
-- hanya `jenis = 'kantor'` dan lokasi diambil dari koordinat kantor OPD,
-- bukan GPS. Pemicu diperluas agar `laporan.cara_penyelesaian` ikut tercatat.
-- ============================================================================

create or replace function public.penyelesaian_after_insert()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.is_final then
    update public.laporan
       set status            = 'selesai',
           selesai_at        = coalesce(selesai_at, new.created_at),
           petugas_id        = coalesce(petugas_id, new.petugas_id),
           cara_penyelesaian = new.jenis
     where id = new.laporan_id;
  else
    update public.laporan
       set status            = case when status in ('diteruskan','ditangguhkan')
                                     then 'dikerjakan'::status_laporan else status end,
           cara_penyelesaian = new.jenis
     where id = new.laporan_id;
  end if;
  return new;
end$$;

select 'Migrasi 23 selesai.' as pesan;
