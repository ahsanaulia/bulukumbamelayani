# Rencana Arsitektur Berikutnya — Aplikasi Warga

Dicatat 11 November 2026. **Belum dikerjakan** — rancangan UI dari Andi masuk bertahap.
Urutan kerja: UI warga dulu → lalu arsitektur Admin KOMINFO, Admin OPD, dan Petugas.

---

## 1. Autentikasi warga pindah ke Google Sign-In

Skema lama (NIK + password dipetakan ke email sintetis `<nik>@warga.laporbulukumba.id`) **ditinggalkan untuk pendaftaran baru**.

Yang baru:

- Layar awal menampilkan **Masuk dengan Google** sebagai pilihan utama, dengan email + kata sandi tetap tersedia sebagai alternatif.
- Berlaku untuk aplikasi Android **maupun versi web** — warga dapat memakai keduanya dengan akun yang sama.
- NIK **tidak lagi dipakai untuk masuk**. Warga melengkapinya setelah berhasil masuk, pada layar Lengkapi Profil.
- Validasi NIK: hapus pembatasan enam digit awal (kode wilayah). Setiap NIK boleh dipakai.
- **Pilihan "masuk sebagai warga / masuk sebagai pegawai" dihapus.** Layar masuk aplikasi warga hanya melayani warga.

### Akun warga lama

**Dibiarkan.** Akun ber-email sintetis `<nik>@warga.laporbulukumba.id` tetap dapat masuk dengan kata sandinya.
Konsekuensinya layar masuk harus menerima tiga jalur sekaligus:

1. Google Sign-In (pendaftar baru)
2. Email + kata sandi (pendaftar baru yang tidak memakai Google)
3. NIK + kata sandi (akun lama — tetap dipetakan ke email sintetis di balik layar)

### Penjaga peran

Karena satu proyek Supabase melayani semua peran, aplikasi warga harus menolak akun yang bukan warga:
bila `profiles.role != 'masyarakat'`, tampilkan pesan "Akun ini bukan akun warga" lalu keluarkan sesinya.
Hal yang sama berlaku terbalik pada aplikasi petugas.

### Google Sign-In berbeda penanganannya per platform

| Platform | Cara kerja | Yang perlu disiapkan |
|---|---|---|
| Web | `signInWithOAuth` → berpindah ke halaman Google → kembali ke `redirectTo` | OAuth Client **tipe Web**; daftarkan alamat situs warga di Authorized redirect URIs Google dan di Redirect URLs Supabase |
| Android | `signInWithOAuth` membuka tab peramban lalu kembali lewat deep link | OAuth Client **tipe Android** (butuh sidik jari SHA‑1 kunci penandatanganan) + skema deep link di `AndroidManifest.xml` |

Keduanya memakai Client ID dan Secret yang sama pada Supabase → Authentication → Providers → Google,
tetapi **OAuth Client di Google Cloud Console harus dua**: satu Web, satu Android.
Sidik jari SHA‑1 yang didaftarkan harus berasal dari kunci rilis, bukan kunci debug —
kalau tidak, Google Sign-In akan jalan saat uji coba tetapi gagal setelah terbit di Play Store.

---

## 2. Beranda warga

Susunan dari atas ke bawah:

1. Header melengkung — lonceng notifikasi, tombol keluar, lambang daerah, nama aplikasi
2. Kartu identitas warga — foto/inisial, nama, NIK, kecamatan, pekerjaan
3. **Tombol Buat Pengaduan**
4. Kartu **Pesan dari Pak Bupati**
5. Kartu **Informasi & Pengumuman**

Navigasi bawah tetap: Beranda · Aduan Saya · (tombol kamera) · Penyelesaian · Profil.

### Perubahan yang diminta

| Yang sekarang | Menjadi |
|---|---|
| Teks tombol "Sampaikan Aduan Anda" beserta keterangan "Potret masalahnya, kirim. Lokasi terisi otomatis." | Teks **"Buat Pengaduan"** saja |
| Tombol berbentuk batang melebar penuh | **Persegi** (rasio 1:1), ukuran sedang, tidak melebar penuh |
| Latar biru tua bergradasi, teks putih | Latar **oranye muda** dengan teks **biru** |
| Kisi **Kategori Aduan** di bagian bawah beranda | **Dihapus** — membingungkan saat warga menggulir ke bawah |

Usulan warna dari palet yang sudah ada:

| Unsur | Token | Nilai |
|---|---|---|
| Latar tombol | `AppTheme.emasMuda` | `#FDF2D8` |
| Teks & ikon | `AppTheme.primer` | `#0B4F8F` |
| Garis tepi | `AppTheme.emas` | `#EFA80B` |

Penempatan: rata tengah di bawah kartu identitas.

Kategori aduan tetap ada di basis data dan tetap dikelola admin lewat menu Kelola Data —
yang dihapus hanya penampilannya di beranda. Pemilihan kategori berpindah ke dalam form laporan.

### Nama aplikasi

Kolom `daerah.nama_aplikasi` **sudah ada** sejak migrasi 01 dan sudah dipakai header beranda,
splash, serta layar masuk. Mengganti nama aplikasi cukup lewat menu **Kelola Data → Identitas Daerah**,
atau `update public.daerah set nama_aplikasi = '…' where is_active;`

Tiga tempat yang **tidak** ikut berubah dari basis data karena nilainya ditanam saat build:

| Tempat | Sumber |
|---|---|
| Nama di bawah ikon launcher Android | `android:label` pada `AndroidManifest.xml` |
| Judul tab peramban | `<title>` pada `web/index.html` |
| Nama di Google Play Store | Play Console |

---

## 3. Form Buat Pengaduan

Menekan **Buat Pengaduan** langsung membuka layar ini — tanpa singgah di pemilihan kategori pada beranda.

### Susunan field

| No | Field | Keterangan |
|---|---|---|
| 1 | **Kategori aduan** | **Dropdown**, isinya dari tabel `kategori_laporan` sehingga admin Kominfo dapat menambah sendiri. Bukan lagi kisi ikon. |
| 2 | **Sembunyikan identitas** | Saklar on/off, tepat di bawah kategori |
| 3 | **Judul Aduan Warga** | Sebelumnya berlabel "Nama aduan" |
| 4 | **Uraian aduan** | Tetap |
| 5 | **Alamat kejadian** | **Baru.** Alamat tertulis tempat kejadian, dicatat berdampingan dengan koordinat GPS |
| 6 | **Foto kondisi** | Tetap, maksimal 4 |
| 7 | **Titik lokasi** | Tetap — koordinat GPS otomatis |

**Dihapus: Tingkat prioritas.** Warga tidak lagi memilih Umum / Penting / Darurat.

### Saklar Sembunyikan identitas

| Saklar | Artinya |
|---|---|
| **Ya / aktif** | Identitas pelapor **tidak muncul** pada aplikasi petugas |
| **Tidak / nonaktif** | Identitas pelapor **muncul** pada aplikasi petugas |

Nilai bawaan: **nonaktif** (identitas tampil). Warga yang ingin anonim mengaktifkannya sendiri.

Keputusan 8 November menutup identitas pelapor dari petugas **secara mutlak**, ditegakkan di lapisan
basis data. Dengan saklar ini aturannya menjadi **kondisional**: petugas melihat identitas pelapor,
kecuali pada laporan yang disembunyikan warga.

Catatan teknis:

- Kolom `laporan.is_anonim` sudah ada di skema sejak migrasi 03 — dipakai langsung untuk saklar ini, tidak perlu kolom baru.
- Fungsi `pelapor_di_opd_saya` diubah: pegawai OPD boleh membaca profil pelapor **bila** `is_anonim = false` pada laporan yang ditugaskan kepadanya. Admin OPD dan admin utama tetap melihat identitas tanpa syarat, termasuk pada laporan anonim, agar tetap dapat menindaklanjuti aduan palsu.
- Kartu "Identitas pelapor dirahasiakan" di layar detail tugas petugas menjadi kondisional, bukan tetap.

### Alamat kejadian

Kolom `laporan.alamat_lokasi` **sudah ada** di skema. Saat ini kolom itu diisi otomatis dari pembacaan
balik koordinat (reverse geocoding) dan tidak dapat disunting warga.

Yang berubah: menjadi **isian teks yang dapat disunting**, sudah terisi awal dari hasil pembacaan balik,
sehingga warga dapat membetulkan atau memperjelas — misalnya menambahkan nama dusun, patokan rumah,
atau nomor tiang listrik. Tidak perlu kolom baru di basis data.

### Akibat dihapusnya tingkat prioritas

Prioritas dipakai dua hal: menghitung batas waktu layanan (SLA), dan mengurutkan antrean di dasbor.
Karena warga tidak lagi menentukannya, perlu diputuskan siapa yang menggantikan.

**Usulan:** aduan masuk dengan prioritas `umum`, lalu **admin Kominfo menetapkan prioritasnya saat
mendisposisikan** — bersamaan dengan memilih SKPD tujuan. Alasannya:

- Kominfo yang paling tahu konteks dan dapat menilai kegentingannya secara seragam.
- Warga cenderung menandai aduannya sendiri sebagai darurat, sehingga prioritas kehilangan arti.
- Batas waktu SLA tetap terhitung, hanya saja dihitung ulang saat disposisi, bukan saat aduan masuk.

Alternatif yang lebih sederhana: hapus prioritas sepenuhnya dan selalu pakai `sla_umum_jam` dari
kategorinya. Lebih bersih, tetapi kehilangan kemampuan mempercepat aduan genting.

> **Perlu keputusan Andi** sebelum migrasi 15 ditulis.

---

## 4. Arah rancangan tampilan

Rujukan yang dikirim Andi: tampilan lembut dan berwarna — kartu bersudut membulat besar, bayangan halus,
latar berwarna muda, tiap bagian punya aksen warnanya sendiri. Bukan kotak-kotak kaku bergaris tegas.

Yang diterapkan:

| Unsur | Arah |
|---|---|
| Sudut kartu | 18–24 px, lebih membulat dari sekarang |
| Bayangan | Halus dan menyebar, bukan garis tepi tegas |
| Latar layar | Bergradasi sangat lembut, bukan abu rata |
| Field isian | Berlatar putih di atas latar lembut, dengan ikon di sebelah kiri |
| Aksen | Tiap kategori membawa warnanya sendiri ke dalam form setelah dipilih |
| Jarak antar-bagian | Lebih lapang; satu bagian satu kartu |
| Tombol kirim | Melebar penuh, sudut membulat, dengan bayangan lembut |

**Batasan:** rujukan itu memakai biru–ungu–merah muda. Untuk aplikasi resmi pemerintah daerah,
palet tetap bertumpu pada **biru dan emas** dari lambang Kabupaten Bulukumba. Kelembutan dan
kelapangan tata letaknya yang diambil, bukan warnanya.

---

## 5. Status laporan

### Lima tahap utama

| Status | Arti | Diubah oleh |
|---|---|---|
| **Diterima** | Laporan masuk ke Dinas Kominfo | sistem, saat laporan dikirim |
| **Diteruskan** | Kominfo telah meneruskan ke OPD terkait | admin utama (disposisi) |
| **Dikerjakan** | Admin OPD telah menugaskan pegawai | admin OPD |
| **Ditangguhkan** | OPD menangguhkan karena alasan tertentu | admin OPD, wajib mengisi deskripsi penangguhan |
| **Selesai** | Petugas atau admin OPD telah menyelesaikan laporan | petugas / admin OPD |

### Dua status di luar alur utama

| Status | Arti | Diubah oleh |
|---|---|---|
| **Ditolak** | Laporan tidak layak ditindaklanjuti | **hanya admin utama Kominfo**, wajib mengisi alasan |
| **Dibatalkan** | Pelapor menarik aduannya sendiri | pelapor, selama belum didisposisikan |

### Aturan penting

**Penolakan hanya ada di tangan Dinas Kominfo, dan hanya sebelum laporan diteruskan.**

- Begitu Kominfo mendisposisikan laporan ke OPD, jalur penolakan tertutup — status tidak bisa lagi menjadi `ditolak`.
- OPD **tidak punya** kewenangan menolak. Bila OPD tidak dapat menindaklanjuti, tindakannya adalah **menangguhkan** disertai deskripsi alasan.
- `ditolak` dan `ditangguhkan` adalah dua hal berbeda dan keduanya tetap ada:
  - *ditolak* = aduan tidak diterima sebagai aduan yang sah (keputusan Kominfo, tahap awal)
  - *ditangguhkan* = aduan sah tetapi penanganannya ditunda (keputusan OPD, tahap lanjutan)

### Pemetaan dari status lama

| Status sekarang | Menjadi |
|---|---|
| `menunggu_verifikasi` | `diterima` |
| `diteruskan` | `diteruskan` (tetap) |
| `diproses` | `dikerjakan` |
| — | `ditangguhkan` (**baru**, perlu kolom deskripsi penangguhan) |
| `selesai` | `selesai` (tetap) |
| `ditolak` | `ditolak` (tetap, kewenangan dipersempit ke admin utama + hanya sebelum disposisi) |
| `dibatalkan` | `dibatalkan` (tetap, kewenangan pelapor) |

---

## 6. Pemisahan aplikasi: empat keluaran dari satu basis kode

Andi berencana membangun ulang aplikasi petugas secara terpisah sehingga terbit dua APK.
Ditambah warga juga harus bisa masuk lewat web, maka keluarannya **empat**: dua APK dan dua situs web.

| Keluaran | Entry point | Pengguna |
|---|---|---|
| APK Warga | `lib/main_warga.dart` | Masyarakat |
| Web Warga | `lib/main_warga.dart` | Masyarakat yang memakai peramban |
| APK Petugas | `lib/main_petugas.dart` | Pegawai OPD |
| Web Dasbor | `lib/main_dashboard.dart` | Admin Kominfo, admin OPD, Bupati |

### Saran: satu repositori, tiga titik masuk

Jangan membuat repositori terpisah. Dart membuang kode yang tidak terjangkau dari entry point-nya,
jadi tiap keluaran hanya membawa modul miliknya sendiri.

```
lib/
  main_warga.dart        → aplikasi warga (Android + web)
  main_petugas.dart      → aplikasi petugas (Android)
  main_dashboard.dart    → dasbor Kominfo / OPD / Bupati (web)

  app/
    warga/router_warga.dart
    petugas/router_petugas.dart
    dashboard/router_dashboard.dart

  core/      dipakai bersama — koneksi Supabase, lokasi, kamera, bunyi, format
  shared/    dipakai bersama — tema, komponen umum
  features/
    auth/        dipakai bersama (layar masuk berbeda per aplikasi)
    laporan/     model & repository dipakai bersama
    masyarakat/  hanya aplikasi warga
    pegawai/     hanya aplikasi petugas
    dashboard/   hanya dasbor web
```

### Perintah build

```
flutter build apk --release -t lib/main_warga.dart   --flavor warga
flutter build apk --release -t lib/main_petugas.dart --flavor petugas

flutter build web --release -t lib/main_warga.dart     -o build/web_warga
flutter build web --release -t lib/main_dashboard.dart -o build/web_dasbor
```

Flavor Android:

| Aplikasi | applicationId | Nama di layar |
|---|---|---|
| Warga | `id.go.bulukumbakab.lapor` | mengikuti keputusan nama aplikasi |
| Petugas | `id.go.bulukumbakab.lapor.petugas` | mengikuti keputusan nama aplikasi, ditambah "Petugas" |

Keduanya dapat terpasang berdampingan di satu perangkat, dan masing-masing punya daftar sendiri di Play Store.

### Dua situs web, dua alamat

Karena entry point-nya berbeda, keduanya adalah hasil build yang berbeda dan **tidak bisa dilayani dari satu alamat**.

| Situs | Alamat yang disarankan | Isi |
|---|---|---|
| Warga | `lapor.bulukumbakab.go.id` | Aplikasi warga versi web |
| Dasbor | `dasbor.lapor.bulukumbakab.go.id` | Dasbor Kominfo, OPD, Bupati |

Keduanya memerlukan berkas `web/_redirects` berisi `/*  /index.html  200` agar menyegarkan halaman
di rute dalam tidak berakhir 404. Keduanya juga harus didaftarkan sebagai Redirect URL di Supabase
dan sebagai Authorized redirect URI di Google Cloud Console.

### Hal khusus versi web warga

| Hal | Keadaan di web | Yang perlu dilakukan |
|---|---|---|
| Lokasi GPS | Peramban ponsel cukup akurat; peramban komputer sering meleset jauh karena memakai lokasi jaringan | Sediakan **penanda peta yang dapat digeser** sebagai pelengkap, supaya warga dapat membetulkan titiknya sendiri. Isian **alamat kejadian** juga menutup sebagian kelemahan ini |
| Kamera | `image_picker` di web membuka pemilih berkas. Di Chrome Android pemilih itu menawarkan kamera; di komputer hanya berkas | Terima apa adanya; ubah label tombol menjadi "Ambil foto atau pilih berkas" |
| Izin lokasi | Hanya diberikan di HTTPS | Sudah terpenuhi selama memakai domain ber-HTTPS |
| Pemberitahuan berbunyi | Peramban memblokir audio sebelum pengguna menyentuh halaman | Sudah ditangani — bunyi baru dimainkan setelah ada interaksi; kegagalan tidak menjatuhkan alur |
| Pemasangan | Warga enggan memasang APK | Jadikan **PWA**: aktifkan service worker dan isi `web/manifest.json` agar dapat "Tambahkan ke layar utama" |
| Ukuran unduhan awal | Web warga tidak membawa modul dasbor, grafik, dan peta | Keuntungan langsung dari pemisahan entry point |

### Mengapa bukan repositori terpisah

| Hal | Satu repo, tiga entry point | Repo terpisah |
|---|---|---|
| Perbaikan bug lapisan data | sekali | berkali-kali, rawan terlewat |
| Perubahan skema basis data | model disunting sekali | model disalin manual, rawan beda |
| Tema & komponen | satu sumber | gampang menyimpang |
| Ukuran keluaran | ramping (kode tak terpakai dibuang) | ramping |
| Daftar Play Store terpisah | ya | ya |
| Kerumitan awal | sedang (atur flavor sekali) | rendah |
| Kerumitan 6 bulan ke depan | rendah | tinggi |

Satu-satunya alasan kuat memakai repositori terpisah adalah bila aplikasi petugas akan dikerjakan tim lain
yang tidak boleh mengakses kode dasbor. Untuk saat ini hal itu tidak berlaku.

---

## 7. Perkiraan pekerjaan

| No | Pekerjaan | Lapisan | Bergantung pada |
|---|---|---|---|
| 1 | Beranda warga: tombol **Buat Pengaduan** persegi oranye muda, hapus kisi kategori | Flutter | — |
| 2 | Form pengaduan: kategori jadi dropdown, saklar sembunyikan identitas, label "Judul Aduan Warga", isian alamat kejadian, hapus prioritas, rapikan tampilan | Flutter | keputusan prioritas |
| 3 | Pecah entry point jadi tiga + atur flavor Android | Struktur proyek | — |
| 4 | Aktifkan Google provider; siapkan OAuth client Web dan Android; daftarkan redirect URL kedua situs | Konfigurasi | — |
| 5 | Migrasi 15: ubah enum status, tambah kolom alasan penangguhan, longgarkan validasi NIK, ubah RLS identitas pelapor jadi kondisional, batasi penolakan ke admin utama, sesuaikan perhitungan SLA | Basis data | arsitektur Kominfo/OPD |
| 6 | Layar masuk warga: Google + email/kata sandi + jalur NIK akun lama, tanpa pemilihan peran | Flutter | 4 |
| 7 | Layar Lengkapi Profil: isian NIK setelah masuk | Flutter | 6 |
| 8 | PWA versi web warga: service worker + manifest | Web | — |
| 9 | Aplikasi petugas dibangun ulang pada entry point sendiri | Flutter | 3 |
| 10 | Dasbor Kominfo & OPD: status baru, tindakan tangguhkan, penetapan prioritas saat disposisi | Flutter | 5 |

Pekerjaan 1 dapat langsung dikerjakan. Pekerjaan 2 menunggu satu keputusan saja (prioritas).

---

## Yang menunggu keputusan Andi

1. **Siapa yang menetapkan prioritas** setelah dihapus dari form warga — Kominfo saat disposisi, atau prioritas dihapus sepenuhnya.
2. **Nama aplikasi** — belum ditentukan klien; sementara memakai isi `daerah.nama_aplikasi`.
