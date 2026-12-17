-- ============================================================================
-- LAPOR BULUKUMBA — 07. STORAGE BUCKET + REALTIME
-- ============================================================================

-- ---------------------------------------------------------------------------
-- BUCKET
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('avatars',       'avatars',       true,  2097152,  array['image/jpeg','image/png','image/webp']),
  ('laporan',       'laporan',       true,  5242880,  array['image/jpeg','image/png','image/webp']),
  ('penyelesaian',  'penyelesaian',  true,  5242880,  array['image/jpeg','image/png','image/webp']),
  ('informasi',     'informasi',     true,  5242880,  array['image/jpeg','image/png','image/webp']),
  ('ucapan',        'ucapan',        true, 10485760,  array['image/jpeg','image/png','image/webp','video/mp4','audio/mpeg']),
  ('master',        'master',        true,  2097152,  array['image/jpeg','image/png','image/webp','image/svg+xml'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- ---------------------------------------------------------------------------
-- POLICY STORAGE
-- Konvensi path: <bucket>/<user_id>/<uuid>.jpg  (folder pertama = pemilik)
-- ---------------------------------------------------------------------------
drop policy if exists "storage_public_read" on storage.objects;
create policy "storage_public_read" on storage.objects
  for select to public
  using (bucket_id in ('avatars','laporan','penyelesaian','informasi','ucapan','master'));

drop policy if exists "storage_user_upload" on storage.objects;
create policy "storage_user_upload" on storage.objects
  for insert to authenticated
  with check (
    bucket_id in ('avatars','laporan','penyelesaian')
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "storage_user_modify" on storage.objects;
create policy "storage_user_modify" on storage.objects
  for update to authenticated
  using (bucket_id in ('avatars','laporan','penyelesaian')
         and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "storage_user_delete" on storage.objects;
create policy "storage_user_delete" on storage.objects
  for delete to authenticated
  using (
    (bucket_id in ('avatars','laporan','penyelesaian')
     and (storage.foldername(name))[1] = auth.uid()::text)
    or public.is_admin_utama()
  );

-- konten resmi (informasi, ucapan, logo/ikon master) hanya admin
drop policy if exists "storage_admin_konten" on storage.objects;
create policy "storage_admin_konten" on storage.objects
  for all to authenticated
  using (bucket_id in ('informasi','ucapan','master')
         and (public.is_admin_utama() or public.is_admin_opd()))
  with check (bucket_id in ('informasi','ucapan','master')
         and (public.is_admin_utama() or public.is_admin_opd()));

-- ---------------------------------------------------------------------------
-- REALTIME
-- ---------------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['laporan','laporan_tanggapan','penyelesaian',
                           'laporan_riwayat','notifikasi','ucapan_penerima',
                           'informasi','jenis_laporan','daerah']
  loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end$$;

-- kirim baris lama pada UPDATE/DELETE agar filter realtime akurat
alter table public.laporan     replica identity full;
alter table public.notifikasi  replica identity full;
