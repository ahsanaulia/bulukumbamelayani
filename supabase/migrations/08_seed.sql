-- ============================================================================
-- LAPOR BULUKUMBA — 08. SEED DATA
-- ============================================================================

-- ---------------------------------------------------------------------------
-- DAERAH
-- ---------------------------------------------------------------------------
insert into public.daerah (nama_kabupaten, nama_aplikasi, nama_bupati, panggilan_bupati, motto, warna_primer)
select 'Kabupaten Bulukumba', 'Lapor Bulukumba', 'Bupati Bulukumba', 'Pak Bupati',
       'Mali Siparappe, Tallang Sipahua', '#1B5E20'
where not exists (select 1 from public.daerah);

-- ---------------------------------------------------------------------------
-- KECAMATAN (10 kecamatan Kabupaten Bulukumba)
-- ---------------------------------------------------------------------------
insert into public.kecamatan (kode, nama) values
  ('73.02.01','Gantarang'),
  ('73.02.02','Ujung Bulu'),
  ('73.02.03','Bonto Bahari'),
  ('73.02.04','Bontotiro'),
  ('73.02.05','Herlang'),
  ('73.02.06','Kajang'),
  ('73.02.07','Bulukumpa'),
  ('73.02.08','Ujung Loe'),
  ('73.02.09','Rilau Ale'),
  ('73.02.10','Kindang')
on conflict (kode) do nothing;

-- Kelurahan di Ujung Bulu (ibukota kabupaten) sebagai contoh awal.
-- Desa/kelurahan lain diinput lewat dashboard KOMINFO (menu Master Wilayah).
insert into public.desa (kecamatan_id, nama, jenis)
select k.id, v.nama, 'kelurahan'
from public.kecamatan k,
     (values ('Kasimpureng'),('Bentenge'),('Terang-Terang'),('Caile'),
             ('Ela-Ela'),('Loka'),('Tanah Kongkong'),('Bintarore'),('Dannuang')) as v(nama)
where k.kode = '73.02.02'
on conflict (kecamatan_id, nama) do nothing;

-- ---------------------------------------------------------------------------
-- PEKERJAAN
-- ---------------------------------------------------------------------------
insert into public.pekerjaan (nama, urutan) values
  ('Petani',1),('Nelayan',2),('Pedagang',3),('Wiraswasta',4),('Karyawan Swasta',5),
  ('PNS/ASN',6),('TNI/Polri',7),('Guru/Dosen',8),('Tenaga Kesehatan',9),
  ('Pelajar/Mahasiswa',10),('Ibu Rumah Tangga',11),('Buruh',12),
  ('Pensiunan',13),('Belum/Tidak Bekerja',14),('Lainnya',99)
on conflict (nama) do nothing;

-- ---------------------------------------------------------------------------
-- OPD
-- ---------------------------------------------------------------------------
insert into public.opd (kode, nama, singkatan, jenis, is_kominfo, urutan) values
  ('KOMINFO','Dinas Komunikasi, Informatika, Statistik dan Persandian','Diskominfo','dinas',true,1),
  ('SETDA','Sekretariat Daerah','Setda','sekretariat',false,2),
  ('PUPR','Dinas Pekerjaan Umum dan Penataan Ruang','PUPR','dinas',false,3),
  ('DINKES','Dinas Kesehatan','Dinkes','dinas',false,4),
  ('RSUD','RSUD H. Andi Sulthan Daeng Radja','RSUD','rumah_sakit',false,5),
  ('DISDIK','Dinas Pendidikan dan Kebudayaan','Disdikbud','dinas',false,6),
  ('DLH','Dinas Lingkungan Hidup dan Kehutanan','DLH','dinas',false,7),
  ('DISHUB','Dinas Perhubungan','Dishub','dinas',false,8),
  ('DINSOS','Dinas Sosial','Dinsos','dinas',false,9),
  ('DUKCAPIL','Dinas Kependudukan dan Pencatatan Sipil','Disdukcapil','dinas',false,10),
  ('DPMD','Dinas Pemberdayaan Masyarakat dan Desa','DPMD','dinas',false,11),
  ('DPMPTSP','Dinas Penanaman Modal dan PTSP','DPMPTSP','dinas',false,12),
  ('PERTANIAN','Dinas Pertanian dan Ketahanan Pangan','Distan','dinas',false,13),
  ('PERIKANAN','Dinas Perikanan','Diskan','dinas',false,14),
  ('PARIWISATA','Dinas Pariwisata','Dispar','dinas',false,15),
  ('KOPUKM','Dinas Koperasi, UKM dan Perdagangan','Diskopukm','dinas',false,16),
  ('SATPOLPP','Satuan Polisi Pamong Praja dan Damkar','Satpol PP','kantor',false,17),
  ('BPBD','Badan Penanggulangan Bencana Daerah','BPBD','badan',false,18),
  ('BAPPEDA','Badan Perencanaan Pembangunan Daerah','Bappelitbangda','badan',false,19),
  ('BKPSDM','Badan Kepegawaian dan PSDM','BKPSDM','badan',false,20),
  ('PERKIM','Dinas Perumahan dan Kawasan Permukiman','Perkim','dinas',false,21),
  ('PDAM','Perumda Air Minum Bulukumba','PDAM','bumd',false,22)
on conflict (kode) do nothing;

-- ---------------------------------------------------------------------------
-- JENIS LAPORAN (tampil sebagai card menu di aplikasi masyarakat)
-- sla: darurat / penting / umum dalam jam
-- ---------------------------------------------------------------------------
insert into public.jenis_laporan (nama, deskripsi, opd_id, warna, urutan, sla_darurat_jam, sla_penting_jam, sla_umum_jam)
select v.nama, v.deskripsi, o.id, v.warna, v.urutan, v.sd, v.sp, v.su
from (values
  ('Jalan & Jembatan Rusak','Jalan berlubang, jembatan rusak, bahu jalan longsor','PUPR','#795548',1,12,48,120),
  ('Drainase & Banjir','Saluran tersumbat, genangan, banjir','PUPR','#0288D1',2,6,24,72),
  ('Penerangan Jalan Umum','Lampu jalan mati atau rusak','PUPR','#FBC02D',3,24,72,168),
  ('Sampah & Kebersihan','Tumpukan sampah, TPS penuh, pengangkutan','DLH','#388E3C',4,12,48,120),
  ('Pencemaran Lingkungan','Limbah, polusi udara, kerusakan lingkungan','DLH','#2E7D32',5,12,48,120),
  ('Air Bersih','Air tidak mengalir, kebocoran pipa, kualitas air','PDAM','#039BE5',6,12,48,120),
  ('Layanan Kesehatan','Puskesmas, pustu, tenaga kesehatan, BPJS','DINKES','#E53935',7,6,24,72),
  ('Layanan Rumah Sakit','Pelayanan RSUD, antrian, fasilitas','RSUD','#D81B60',8,6,24,72),
  ('Pendidikan & Sekolah','Sarana sekolah, guru, biaya, PPDB','DISDIK','#1E88E5',9,24,72,168),
  ('Bantuan Sosial','PKH, BPNT, bantuan tidak tepat sasaran','DINSOS','#8E24AA',10,24,72,168),
  ('Administrasi Kependudukan','KTP, KK, akta, layanan Dukcapil','DUKCAPIL','#00897B',11,24,72,168),
  ('Ketertiban Umum','PKL, reklame liar, gangguan ketertiban','SATPOLPP','#5D4037',12,6,24,72),
  ('Kebakaran','Kebakaran rumah, lahan, hutan','SATPOLPP','#F4511E',13,1,3,12),
  ('Bencana Alam','Longsor, angin puting beliung, gempa, abrasi','BPBD','#C62828',14,1,6,24),
  ('Perhubungan & Lalu Lintas','Rambu, terminal, angkutan umum, parkir','DISHUB','#455A64',15,12,48,120),
  ('Pertanian & Irigasi','Pupuk, irigasi, hama, alsintan','PERTANIAN','#689F38',16,24,72,168),
  ('Perikanan & Kelautan','Nelayan, TPI, alat tangkap, bantuan','PERIKANAN','#0097A7',17,24,72,168),
  ('Pariwisata','Destinasi wisata, retribusi, fasilitas','PARIWISATA','#F9A825',18,24,72,168),
  ('Perizinan & Investasi','Izin usaha, OSS, layanan PTSP','DPMPTSP','#6D4C41',19,24,72,168),
  ('Perumahan & Permukiman','Rumah tidak layak huni, sanitasi','PERKIM','#7B1FA2',20,24,72,168),
  ('Pelayanan Desa/Kelurahan','Dana desa, layanan aparat desa','DPMD','#00695C',21,24,72,168),
  ('Aparatur & Pelayanan Publik','Perilaku ASN, pungli, kualitas layanan','SETDA','#37474F',22,12,48,120),
  ('Lainnya','Aduan lain yang belum tercakup','KOMINFO','#546E7A',99,24,72,168)
) as v(nama, deskripsi, kode_opd, warna, urutan, sd, sp, su)
join public.opd o on o.kode = v.kode_opd
where not exists (select 1 from public.jenis_laporan j where j.nama = v.nama);

-- ---------------------------------------------------------------------------
-- CATATAN: membuat admin utama KOMINFO
-- 1) Buat user di Authentication → Add user (mis. admin@bulukumbakab.go.id)
-- 2) Jalankan:
--    update public.profiles
--       set role = 'admin_utama',
--           opd_id = (select id from public.opd where kode = 'KOMINFO'),
--           nama_lengkap = 'Administrator KOMINFO',
--           is_active = true, is_verified = true
--     where email = 'admin@bulukumbakab.go.id';
-- 3) Akun Bupati: role = 'bupati', opd_id = KOMINFO (dashboard sama, read-only).
-- ---------------------------------------------------------------------------
