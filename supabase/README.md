# Skema Supabase — Lapor Bulukumba

## Cara pakai
Jalankan berurutan di **Supabase Dashboard → SQL Editor** (aman diulang / idempotent):

```
01_enum_master.sql        enum + daerah, kecamatan, desa, pekerjaan, opd, jenis_laporan
02_profiles.sql           profiles (semua role) terhubung auth.users
03_laporan.sql            laporan, foto, tag OPD, tanggapan, penyelesaian, riwayat
04_informasi_ucapan.sql   informasi, ucapan bupati + penerima, notifikasi
05_functions_triggers.sql helper role, nomor tiket, SLA, riwayat, fanout ucapan, view
06_rls.sql                RLS policy per role
07_storage_realtime.sql   bucket storage + publication realtime
08_seed.sql               data awal Bulukumba
```

Sudah diuji end-to-end pada PostgreSQL 16 (16 skenario: alur laporan, isolasi RLS antar
OPD, perhitungan SLA, targeting ucapan) — semua lulus, dan aman dijalankan dua kali.

## Setelah migrasi
1. Authentication → Add user, mis. `admin@bulukumbakab.go.id`.
2. Jadikan admin utama:
```sql
update public.profiles
   set role='admin_utama',
       opd_id=(select id from public.opd where kode='KOMINFO'),
       nama_lengkap='Administrator KOMINFO', is_verified=true
 where email='admin@bulukumbakab.go.id';
```
3. Akun Bupati: `role='bupati'` (dashboard KOMINFO, read-only).

## Role → tampilan aplikasi
| role | shell yang dibuka setelah login |
|---|---|
| `masyarakat` | Aplikasi Android masyarakat |
| `pegawai_opd` | Aplikasi Android pegawai (laporan → penyelesaian → foto) |
| `admin_opd` | Dashboard Admin OPD |
| `admin_utama` | Dashboard KOMINFO (seluruh kabupaten + kelola OPD/user/rules) |
| `bupati` | Dashboard KOMINFO, read-only |

## Login masyarakat: NIK + password
Aplikasi menyusun email sintetis dari NIK:

```dart
String emailDariNik(String nik) => '$nik@warga.laporbulukumba.id';
```

- **Register:** `signUp(email: emailDariNik(nik), password: pw, data: {...})`
  — metadata yang dibaca trigger `handle_new_user`: `nama_lengkap, nik, role,
  jenis_kelamin, tanggal_lahir, no_hp, alamat, rt, rw, desa_id, kecamatan_id,
  pekerjaan_id, pekerjaan_lain, opd_id, jabatan, nip, avatar_url`.
  Untuk `pegawai_opd` / `admin_opd`, `opd_id` **wajib** ada di metadata.
- **Login:** `signInWithPassword(email: emailDariNik(nik), password: pw)`.
- Cek NIK sudah terdaftar (boleh dipanggil anon): `rpc('cek_nik_terdaftar', {'p_nik': nik})`.
- Di Supabase Auth matikan *Confirm email* agar warga bisa langsung masuk.

## Alur status laporan
```
menunggu_verifikasi ──approve KOMINFO──> diteruskan ──assign petugas──> diproses
        │                                                                   │
        └──tolak──> ditolak                     penyelesaian is_final ──> selesai
```
- Laporan **tidak terlihat OPD** sebelum `approved_kominfo = true`.
- Wajib saat lapor: `latitude`, `longitude` + minimal 1 baris `laporan_foto`.
- Wajib saat penyelesaian: `latitude`, `longitude` + `penyelesaian_foto`.
- `batas_sla_at` dihitung otomatis dari `jenis_laporan.sla_*_jam` sesuai prioritas
  (`umum` / `penting` / `darurat`).
- Kolom kinerja terisi otomatis: `durasi_verifikasi_menit`, `durasi_penugasan_menit`,
  `durasi_pengerjaan_menit`, `durasi_total_menit`, `is_tepat_waktu`.
- Setiap perubahan status dicatat di `laporan_riwayat` + notifikasi otomatis.

## OPD tambahan (tag)
`laporan_opd_tag` — masyarakat boleh men-tag OPD lain (mis. laporan kesehatan
di-tag ke RSUD). OPD yang di-tag melihat laporan tersebut di dashboard-nya
persis seperti OPD utama.

## Ucapan Bupati
`ucapan.target` (jsonb), lalu panggil `rpc('fanout_ucapan', {'p_ucapan_id': id})`:

```jsonc
{}                                                   // broadcast semua warga
{"profile_ids": ["uuid"]}                            // personal
{"desa_ids": ["uuid"], "gender": "P",
 "usia_min": 17, "usia_max": 40,
 "kecamatan_ids": [], "pekerjaan_ids": ["uuid"]}     // komunal
```
Fanout mengisi `ucapan_penerima` + notifikasi, dan menerbitkan ucapan.

## View siap pakai untuk dashboard
- `v_laporan_detail` — laporan + jenis, OPD, pelapor, petugas, wilayah, jumlah foto/tanggapan, tag.
- `v_statistik_opd` — total/menunggu/diproses/selesai/terlambat, rata-rata jam, rata-rata rating per OPD.
- `v_kinerja_petugas` — beban & ketepatan waktu tiap pegawai.

Semua view memakai `security_invoker` sehingga tetap mengikuti RLS pemanggil.

## Storage
Bucket: `avatars`, `laporan`, `penyelesaian`, `informasi`, `ucapan`, `master`.
Konvensi path upload user: `<bucket>/<user_id>/<uuid>.jpg` (folder pertama = pemilik,
dipakai oleh policy storage).

## Realtime
Aktif untuk: `laporan`, `laporan_tanggapan`, `penyelesaian`, `laporan_riwayat`,
`notifikasi`, `ucapan_penerima`, `informasi`, `jenis_laporan`, `daerah`.
`laporan` dan `notifikasi` memakai `replica identity full` agar filter realtime akurat.
