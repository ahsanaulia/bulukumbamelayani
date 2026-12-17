-- ============================================================================
-- LAPOR BULUKUMBA — 12. BOOTSTRAP SUPER ADMIN PERTAMA
--
-- Jalankan SEKALI di Supabase → SQL Editor. Skrip ini berjalan sebagai
-- pemilik database sehingga tidak melewati pemeriksaan peran — memang begitu,
-- karena belum ada satu pun admin yang bisa memberi izin.
--
-- GANTI tiga nilai di bawah sebelum dijalankan.
-- Setelah login pertama, ganti kata sandinya lewat aplikasi.
-- ============================================================================

do $$
declare
  -- >>>>>>>>>>>>>>>> UBAH BAGIAN INI <<<<<<<<<<<<<<<<
  v_email    text := 'admin@bulukumbakab.go.id';
  v_password text := '@LaporBulukumba2026';
  v_nama     text := 'Administrator Diskominfo';
  v_jabatan  text := 'Administrator Sistem';
  -- >>>>>>>>>>>>>>>>>>>>>>><<<<<<<<<<<<<<<<<<<<<<<<<<

  v_id  uuid := gen_random_uuid();
  v_opd uuid;
begin
  select o.id into v_opd from public.opd o where o.is_kominfo limit 1;
  if v_opd is null then
    raise exception 'OPD dengan is_kominfo = true belum ada. Jalankan 08_seed.sql lebih dulu.';
  end if;

  -- Bila email sudah terdaftar, cukup naikkan perannya menjadi super admin.
  if exists (select 1 from auth.users u where lower(u.email) = lower(v_email)) then
    select u.id into v_id from auth.users u where lower(u.email) = lower(v_email);
    update public.profiles
       set role = 'admin_utama',
           opd_id = v_opd,
           nama_lengkap = v_nama,
           jabatan = v_jabatan,
           is_active = true,
           is_verified = true
     where id = v_id;
    raise notice 'Akun % sudah ada — perannya dinaikkan menjadi admin_utama (id %)', v_email, v_id;
    return;
  end if;

  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password,
    email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
    created_at, updated_at,
    confirmation_token, recovery_token, email_change_token_new, email_change
  ) values (
    '00000000-0000-0000-0000-000000000000',
    v_id, 'authenticated', 'authenticated',
    lower(v_email),
    extensions.crypt(v_password, extensions.gen_salt('bf')),
    now(),
    '{"provider":"email","providers":["email"]}'::jsonb,
    jsonb_build_object(
      'role', 'admin_utama',
      'nama_lengkap', v_nama,
      'opd_id', v_opd::text,
      'jabatan', v_jabatan
    ),
    now(), now(), '', '', '', ''
  );

  insert into auth.identities (
    id, user_id, provider_id, identity_data, provider,
    last_sign_in_at, created_at, updated_at
  ) values (
    gen_random_uuid(), v_id, v_id::text,
    jsonb_build_object('sub', v_id::text, 'email', lower(v_email)),
    'email', now(), now(), now()
  );

  -- Trigger handle_new_user() sudah membuat baris profiles; pastikan lengkap.
  update public.profiles
     set role = 'admin_utama',
         opd_id = v_opd,
         nama_lengkap = v_nama,
         jabatan = v_jabatan,
         is_active = true,
         is_verified = true
   where id = v_id;

  raise notice 'Super admin dibuat: % (id %)', v_email, v_id;
end$$;

-- Periksa hasilnya
select p.id, p.nama_lengkap, p.role, p.is_active, p.is_verified,
       o.nama as opd, u.email
from public.profiles p
join auth.users u on u.id = p.id
left join public.opd o on o.id = p.opd_id
where p.role in ('admin_utama', 'bupati');
