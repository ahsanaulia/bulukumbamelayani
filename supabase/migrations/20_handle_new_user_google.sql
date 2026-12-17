-- ============================================================================
-- LAPOR BULUKUMBA — 20. handle_new_user(): dukung metadata Google Sign-In
--
-- supabase-gotrue menormalkan klaim Google (signInWithIdToken) ke kunci
-- 'full_name' dan 'avatar_url' pada raw_user_meta_data, BUKAN 'nama_lengkap'
-- milik form kita. Tambahkan fallback agar nama tidak jatuh ke potongan
-- email untuk akun yang masuk lewat Google. Aman diulang.
-- ============================================================================
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare m jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
begin
  insert into public.profiles (
    id, role, nik, nip, nama_lengkap, jenis_kelamin, tanggal_lahir, no_hp, email,
    alamat, rt, rw, desa_id, kecamatan_id, pekerjaan_id, pekerjaan_lain,
    opd_id, jabatan, avatar_url
  ) values (
    new.id,
    coalesce((m->>'role')::app_role, 'masyarakat'),
    nullif(m->>'nik',''),
    nullif(m->>'nip',''),
    coalesce(
      nullif(m->>'nama_lengkap',''),
      nullif(m->>'full_name',''),
      nullif(m->>'name',''),
      split_part(new.email,'@',1)
    ),
    nullif(m->>'jenis_kelamin','')::jenis_kelamin,
    nullif(m->>'tanggal_lahir','')::date,
    nullif(m->>'no_hp',''),
    new.email,
    nullif(m->>'alamat',''),
    nullif(m->>'rt',''),
    nullif(m->>'rw',''),
    nullif(m->>'desa_id','')::uuid,
    nullif(m->>'kecamatan_id','')::uuid,
    nullif(m->>'pekerjaan_id','')::uuid,
    nullif(m->>'pekerjaan_lain',''),
    nullif(m->>'opd_id','')::uuid,
    nullif(m->>'jabatan',''),
    coalesce(nullif(m->>'avatar_url',''), nullif(m->>'picture',''))
  )
  on conflict (id) do nothing;
  return new;
end$$;

select 'Migrasi 20 selesai.' as pesan;
