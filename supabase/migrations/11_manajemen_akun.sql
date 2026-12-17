-- ============================================================================
-- LAPOR BULUKUMBA — 11. MANAJEMEN AKUN OLEH SUPER ADMIN
--
-- Aturan:
--   • admin_utama (super admin KOMINFO)  : melihat seluruh data kabupaten,
--                                          membuat akun admin OPD, pegawai,
--                                          dan super admin lain.
--   • admin_opd                          : TIDAK dapat membuat admin.
--                                          Hanya boleh membuat pegawai di
--                                          OPD-nya sendiri.
--
-- Semua fungsi di bawah SECURITY DEFINER dan memeriksa peran pemanggil,
-- sehingga aman dipanggil langsung dari aplikasi lewat rpc().
-- Aman dijalankan ulang.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- HELPER INTERNAL — membuat baris auth.users + auth.identities
-- Trigger handle_new_user() yang sudah ada akan membentuk baris profiles
-- dari raw_user_meta_data.
-- ---------------------------------------------------------------------------
create or replace function public._buat_user_auth(
  p_email    text,
  p_password text,
  p_meta     jsonb
)
returns uuid
language plpgsql
security definer
set search_path = public, extensions, auth
as $$
declare
  v_id uuid := gen_random_uuid();
begin
  if p_email is null or position('@' in p_email) = 0 then
    raise exception 'Email tidak valid';
  end if;
  if p_password is null or length(p_password) < 6 then
    raise exception 'Kata sandi minimal 6 karakter';
  end if;
  if exists (select 1 from auth.users u where lower(u.email) = lower(p_email)) then
    raise exception 'Email % sudah dipakai akun lain', p_email;
  end if;

  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password,
    email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
    created_at, updated_at,
    confirmation_token, recovery_token, email_change_token_new, email_change
  ) values (
    '00000000-0000-0000-0000-000000000000',
    v_id,
    'authenticated',
    'authenticated',
    lower(p_email),
    crypt(p_password, gen_salt('bf')),
    now(),                                  -- langsung terkonfirmasi
    '{"provider":"email","providers":["email"]}'::jsonb,
    coalesce(p_meta, '{}'::jsonb),
    now(), now(),
    '', '', '', ''
  );

  insert into auth.identities (
    id, user_id, provider_id, identity_data, provider,
    last_sign_in_at, created_at, updated_at
  ) values (
    gen_random_uuid(), v_id, v_id::text,
    jsonb_build_object('sub', v_id::text, 'email', lower(p_email)),
    'email', now(), now(), now()
  );

  return v_id;
end$$;

revoke all on function public._buat_user_auth(text, text, jsonb) from public;

-- ---------------------------------------------------------------------------
-- 1. SUPER ADMIN membuat akun ADMIN OPD
-- ---------------------------------------------------------------------------
create or replace function public.buat_akun_admin_opd(
  p_email    text,
  p_password text,
  p_nama     text,
  p_opd_id   uuid,
  p_nip      text default null,
  p_jabatan  text default null,
  p_no_hp    text default null
)
returns uuid
language plpgsql
security definer
set search_path = public, extensions, auth
as $$
declare v_id uuid;
begin
  if not public.is_admin_utama() then
    raise exception 'Hanya admin utama (KOMINFO) yang dapat membuat akun admin OPD';
  end if;
  if not exists (select 1 from public.opd o where o.id = p_opd_id) then
    raise exception 'OPD tidak ditemukan';
  end if;

  v_id := public._buat_user_auth(
    p_email, p_password,
    jsonb_build_object(
      'role', 'admin_opd',
      'nama_lengkap', p_nama,
      'opd_id', p_opd_id::text,
      'nip', p_nip,
      'jabatan', p_jabatan,
      'no_hp', p_no_hp
    )
  );

  update public.profiles set is_verified = true where id = v_id;
  return v_id;
end$$;

-- ---------------------------------------------------------------------------
-- 2. Membuat akun PEGAWAI (petugas lapangan)
--    Boleh oleh super admin, atau admin OPD untuk OPD-nya sendiri.
-- ---------------------------------------------------------------------------
create or replace function public.buat_akun_petugas(
  p_email    text,
  p_password text,
  p_nama     text,
  p_opd_id   uuid,
  p_nip      text default null,
  p_jabatan  text default null,
  p_no_hp    text default null
)
returns uuid
language plpgsql
security definer
set search_path = public, extensions, auth
as $$
declare v_id uuid;
begin
  if not (
    public.is_admin_utama()
    or (public.is_admin_opd() and p_opd_id = public.auth_opd_id())
  ) then
    raise exception 'Anda tidak berhak membuat akun pegawai pada OPD tersebut';
  end if;
  if not exists (select 1 from public.opd o where o.id = p_opd_id) then
    raise exception 'OPD tidak ditemukan';
  end if;

  v_id := public._buat_user_auth(
    p_email, p_password,
    jsonb_build_object(
      'role', 'pegawai_opd',
      'nama_lengkap', p_nama,
      'opd_id', p_opd_id::text,
      'nip', p_nip,
      'jabatan', p_jabatan,
      'no_hp', p_no_hp
    )
  );

  update public.profiles set is_verified = true where id = v_id;
  return v_id;
end$$;

-- ---------------------------------------------------------------------------
-- 3. Membuat SUPER ADMIN / akun BUPATI tambahan (hanya super admin)
-- ---------------------------------------------------------------------------
create or replace function public.buat_akun_admin_utama(
  p_email    text,
  p_password text,
  p_nama     text,
  p_role     text default 'admin_utama',   -- 'admin_utama' atau 'bupati'
  p_jabatan  text default null,
  p_no_hp    text default null
)
returns uuid
language plpgsql
security definer
set search_path = public, extensions, auth
as $$
declare
  v_id  uuid;
  v_opd uuid;
begin
  if not public.is_admin_utama() then
    raise exception 'Hanya admin utama yang dapat membuat akun ini';
  end if;
  if p_role not in ('admin_utama', 'bupati') then
    raise exception 'Role harus admin_utama atau bupati';
  end if;

  select o.id into v_opd from public.opd o where o.is_kominfo limit 1;

  v_id := public._buat_user_auth(
    p_email, p_password,
    jsonb_build_object(
      'role', p_role,
      'nama_lengkap', p_nama,
      'opd_id', v_opd::text,
      'jabatan', p_jabatan,
      'no_hp', p_no_hp
    )
  );

  update public.profiles set is_verified = true where id = v_id;
  return v_id;
end$$;

-- ---------------------------------------------------------------------------
-- 4. Ganti kata sandi pengguna lain
--    Super admin: siapa pun. Admin OPD: pegawai di OPD-nya saja.
-- ---------------------------------------------------------------------------
create or replace function public.ubah_password_pengguna(
  p_user_id  uuid,
  p_password text
)
returns void
language plpgsql
security definer
set search_path = public, extensions, auth
as $$
declare v_role app_role; v_opd uuid;
begin
  select p.role, p.opd_id into v_role, v_opd
  from public.profiles p where p.id = p_user_id;

  if v_role is null then
    raise exception 'Pengguna tidak ditemukan';
  end if;
  if length(coalesce(p_password, '')) < 6 then
    raise exception 'Kata sandi minimal 6 karakter';
  end if;

  if not (
    public.is_admin_utama()
    or (public.is_admin_opd()
        and v_role = 'pegawai_opd'
        and v_opd = public.auth_opd_id())
  ) then
    raise exception 'Anda tidak berhak mengubah kata sandi pengguna ini';
  end if;

  update auth.users
     set encrypted_password = crypt(p_password, gen_salt('bf')),
         updated_at = now()
   where id = p_user_id;
end$$;

-- ---------------------------------------------------------------------------
-- 5. Aktifkan / nonaktifkan akun
-- ---------------------------------------------------------------------------
create or replace function public.set_status_pengguna(
  p_user_id uuid,
  p_aktif   boolean
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare v_role app_role; v_opd uuid;
begin
  select p.role, p.opd_id into v_role, v_opd
  from public.profiles p where p.id = p_user_id;

  if v_role is null then
    raise exception 'Pengguna tidak ditemukan';
  end if;
  if p_user_id = auth.uid() then
    raise exception 'Tidak dapat menonaktifkan akun sendiri';
  end if;

  if not (
    public.is_admin_utama()
    or (public.is_admin_opd()
        and v_role = 'pegawai_opd'
        and v_opd = public.auth_opd_id())
  ) then
    raise exception 'Anda tidak berhak mengubah status pengguna ini';
  end if;

  update public.profiles set is_active = p_aktif where id = p_user_id;
end$$;

-- ---------------------------------------------------------------------------
-- HAK PANGGIL
-- ---------------------------------------------------------------------------
grant execute on function public.buat_akun_admin_opd(text, text, text, uuid, text, text, text) to authenticated;
grant execute on function public.buat_akun_petugas(text, text, text, uuid, text, text, text) to authenticated;
grant execute on function public.buat_akun_admin_utama(text, text, text, text, text, text) to authenticated;
grant execute on function public.ubah_password_pengguna(uuid, text) to authenticated;
grant execute on function public.set_status_pengguna(uuid, boolean) to authenticated;

comment on function public.buat_akun_admin_opd(text, text, text, uuid, text, text, text) is
  'Super admin KOMINFO membuat akun admin OPD. OPD tidak dapat membuat admin sendiri.';
