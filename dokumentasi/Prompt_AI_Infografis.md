# Prompt AI Image Generator — Infografis "Lapor Bulukumba"

Kumpulan prompt untuk membuat infografis yang dapat dipakai pada laporan cetak, media sosial Dinas Kominfo, spanduk sosialisasi, dan lampiran presentasi.

---

## 0. Baca ini dulu

Infografis adalah **gambar yang penuh teks dan angka** — dan di situlah AI image generator paling sering gagal. Karena itu dokumen ini menyediakan **dua jalur**, pilih sesuai alat yang Anda punya.

| Jalur | Alat | Hasil | Kapan dipakai |
|---|---|---|---|
| **A — Rangka kosong** (disarankan) | Midjourney, Flux, Imagen, Stable Diffusion | Tata letak dan ilustrasi tanpa teks; Anda isi sendiri teksnya di Canva | Semua kebutuhan resmi: laporan, presentasi, spanduk |
| **B — Langsung berteks** | Gemini (Nano Banana), GPT Image, Ideogram 3.0 | Infografis lengkap dengan tulisan | Media sosial, draf cepat — **wajib diperiksa ejaannya** |

> **Peringatan.** Jangan pernah menyerahkan **angka** kepada AI. Model akan mengarang. Setiap angka pada infografis akhir harus Anda ketik sendiri dari data dasbor.

---

## 1. Blok Gaya Dasar Infografis

Tempelkan di akhir setiap prompt.

```
STYLE: modern government infographic, flat vector, clean editorial layout,
generous white space, thin 2-3px rounded strokes, subtle soft shadows,
no 3D, no photo-realism, no gradients on text areas.
COLOR PALETTE (strict): deep navy #06315C, primary blue #0B4F8F,
bright blue #1877C7, pale blue #E4EFFA, gold #EFA80B, warm gold #C98600,
green #1E7A46, red #C62828, off-white background #F3F6FA.
FEEL: trustworthy Indonesian public service, calm and orderly, not corporate,
not playful, not childish.
```

**Negative prompt:**

```
no text, no letters, no numbers, no typography, no watermark, no logo,
no gibberish writing, no cluttered layout, no neon colors, no 3D render,
no drop shadow overload, no stock icons mixed styles, no western imagery
```

*(Untuk Jalur B, hapus `no text, no letters, no numbers, no typography` dari negative prompt.)*

---

## 2. Infografis 1 — Alur Aduan Empat Langkah

**Ini infografis paling penting.** Dipakai untuk sosialisasi ke warga.

### Jalur A — rangka kosong

```
Vertical infographic layout, portrait 4:5, on off-white #F3F6FA background.
Four numbered circular badges arranged in a single downward column,
connected by a thin vertical dotted line with small arrowheads.
Each badge holds one simple flat line illustration:
  1. an Indonesian woman photographing a broken pipe with a smartphone
  2. a civil servant at a desk with a glowing notification bell above a laptop
  3. a field technician in blue uniform kneeling to repair the pipe
  4. a smartphone showing a soft green checkmark glow
To the right of each badge, leave a clean EMPTY rectangular area for text.
Header band at the top and footer band at the bottom, both left EMPTY.
Absolutely no text, no numbers, no labels anywhere in the image.

[TEMPEL BLOK GAYA DASAR]
--ar 4:5
```

**Teks yang Anda isi sendiri:**

- Judul: **CARA MELAPOR DI LAPOR BULUKUMBA**
- Langkah 1 — **Anda melapor.** Potret masalahnya, tulis keluhan Anda. Lokasi terisi otomatis.
- Langkah 2 — **Dinas menerima seketika.** Aduan langsung masuk ke dinas yang berwenang.
- Langkah 3 — **Petugas turun ke lapangan.** Anda dapat memantau perkembangannya.
- Langkah 4 — **Selesai dengan bukti.** Anda menerima foto hasil perbaikannya.
- Footer: Dinas Komunikasi dan Informatika Kabupaten Bulukumba

### Jalur B — langsung berteks

```
Clean vertical infographic in Bahasa Indonesia, portrait 4:5.
Title at top in bold navy: "CARA MELAPOR DI LAPOR BULUKUMBA"
Four numbered steps in a vertical column, each with a small flat vector
illustration on the left and short Indonesian text on the right:
  1. "ANDA MELAPOR" — foto masalah, lokasi otomatis
  2. "DINAS MENERIMA" — langsung masuk ke dinas berwenang
  3. "PETUGAS BEKERJA" — turun ke lapangan
  4. "SELESAI DENGAN BUKTI" — Anda menerima foto hasilnya
Footer bar in navy with the text: "Dinas Komunikasi dan Informatika Kabupaten Bulukumba"
Typography: clean geometric sans-serif, correct Indonesian spelling, high legibility.

[TEMPEL BLOK GAYA DASAR]
--ar 4:5
```

---

## 3. Infografis 2 — Sebelum dan Sesudah

```
Horizontal comparison infographic, 16:9, split into two equal halves
by a thin vertical gold line.
LEFT HALF, muted grey-blue tones: chaotic scattered paper notes and empty
message bubbles drifting in many directions, a small government building in
the corner unreachable, broken dotted paths, a tangled knot shape.
RIGHT HALF, full color navy and blue: the same elements reorganised into
one clean funnel that splits into four tidy parallel streams, each ending
at its own small building icon, with a small shield and a checkmark badge.
A vertical EMPTY label strip at the top of each half for a heading.
No text, no letters, no numbers anywhere.

[TEMPEL BLOK GAYA DASAR]
--ar 16:9
```

**Teks Anda:** kiri "SEBELUM — aduan tercecer" · kanan "SESUDAH — satu pintu, tercatat, terukur"

---

## 4. Infografis 3 — Peran dan Kewenangan

```
Horizontal infographic, 16:9, off-white background.
Five vertical cards of equal width arranged side by side, each with a
rounded rectangle border, a circular icon at the top, and a large EMPTY
area below for text.
Card icons from left to right:
  1. a citizen with a smartphone
  2. a field technician with a helmet and toolbox
  3. an office administrator at a desk
  4. a network hub with connected nodes
  5. a formal official figure with a small crown-like badge above
Each card uses a different accent color from the palette: blue, green,
bright blue, navy, gold. A thin horizontal connector line runs behind all
five cards.
No text, no letters, no numbers anywhere.

[TEMPEL BLOK GAYA DASAR]
--ar 16:9
```

**Teks Anda per kartu:**

| Kartu | Judul | Isi singkat |
|---|---|---|
| 1 | MASYARAKAT | Mengirim aduan, memantau, menilai hasil |
| 2 | PETUGAS OPD | Menerima tugas, mengerjakan, mengirim bukti |
| 3 | ADMIN OPD | Mengelola aduan OPD-nya, menugaskan petugas |
| 4 | DINAS KOMINFO | Mengelola sistem, akun, data induk, menjaga mutu |
| 5 | BUPATI | Melihat seluruh data kabupaten (hanya baca) |

---

## 5. Infografis 4 — Arsitektur Sistem

```
Clean technical architecture diagram, 16:9, off-white background,
isometric flat vector, thin strokes.
Three layers stacked vertically with generous spacing:
  TOP: three device shapes in a row — two smartphones and one laptop,
       each with a blank screen
  MIDDLE: a single wide rounded rectangle representing an application layer,
       with three small blank sub-blocks inside it
  BOTTOM: a wide rounded rectangle containing five small blank sub-blocks
       and one database cylinder icon on the right, plus a small shield icon
Thin blue connector lines with small arrowheads link the layers vertically;
one connector is drawn as a lightning bolt to suggest a live connection.
Every block is EMPTY — no text, no letters, no numbers, no labels.

[TEMPEL BLOK GAYA DASAR]
--ar 16:9
```

**Label yang Anda tulis sendiri:**

- Lapis atas: Aplikasi Masyarakat (Android) · Aplikasi Petugas (Android) · Dasbor Monitor (Web)
- Lapis tengah: Satu Basis Kode Flutter — Perutean berdasarkan peran
- Lapis bawah: Autentikasi · Basis Data + Keamanan Baris · Penyimpanan Berkas · Realtime · Fungsi Terkendali
- Panah kilat: Sambungan langsung (realtime)

---

## 6. Infografis 5 — Capaian Kinerja (untuk laporan berkala)

```
Dashboard-style statistics infographic, 16:9, off-white background.
Top row: four large rounded stat cards side by side, each containing a small
circular icon at the top left and a large EMPTY space below for a number
and a caption. Card accent colors: navy, bright blue, green, red.
Middle left: an empty donut chart drawn as four coloured arcs with no labels.
Middle right: an empty horizontal bar chart — five bars of different lengths
in shades of blue, with EMPTY label space on the left of each bar.
Bottom: a simplified outline map of a coastal Indonesian regency dotted with
small glowing location pins in blue and gold.
No text, no letters, no numbers, no legends anywhere.

[TEMPEL BLOK GAYA DASAR]
--ar 16:9
```

**Isi angka dari dasbor Anda sendiri:**

| Kartu | Sumber angka |
|---|---|
| Total aduan | Kartu ringkasan halaman Insight |
| Selesai | Kartu ringkasan halaman Insight |
| Rata-rata waktu penyelesaian | Kolom rata-rata jam penyelesaian pada statistik OPD |
| Ketepatan waktu (%) | Perbandingan tepat waktu terhadap total selesai |
| Grafik lingkaran | Sebaran status aduan |
| Grafik batang | Jumlah aduan per OPD |
| Peta | Titik sebaran aduan |

> Untuk laporan resmi, **lebih baik pakai tangkapan layar dasbor asli** daripada ilustrasi. Infografis ini untuk media sosial dan spanduk.

---

## 7. Infografis 6 — Jaminan Keamanan Data

```
Vertical infographic, portrait 4:5, off-white background.
A large translucent blue shield occupies the upper center. Inside the shield,
a database cylinder. Below the shield, four separate sealed glass compartments
arranged in a 2x2 grid, each containing a small government building icon of a
different color — visually isolated, no lines connecting them to each other.
A single gold key icon floats above the shield.
Below the grid, four small circular checkmark badges in a row, each with an
EMPTY caption area beneath it.
No text, no letters, no numbers anywhere.

[TEMPEL BLOK GAYA DASAR]
--ar 4:5
```

**Teks Anda pada empat badge:**
1. Data terpisah antar-OPD
2. Kata sandi terenkripsi
3. Akun Bupati hanya baca
4. Data milik Pemkab Bulukumba

---

## 8. Infografis 7 — Poster Sosialisasi Warga

```
Vertical public service poster, portrait 3:4, for an Indonesian regency.
Upper third: a warm illustration of a young Indonesian woman in hijab
photographing a pothole on a village street with her smartphone; palm trees,
red-tile roofs and morning light behind her.
Middle third: a large EMPTY rounded panel in pale blue #E4EFFA for a headline
and three short lines of text.
Lower third: three small circular icons in a row — a smartphone, a location
pin, and a checkmark — each with an EMPTY caption area beneath, and a wide
EMPTY navy footer band at the very bottom.
Warm, inviting, dignified. No text, no letters, no numbers anywhere.

[TEMPEL BLOK GAYA DASAR]
--ar 3:4
```

**Teks Anda:**
- Judul besar: **ADA MASALAH DI SEKITAR ANDA? LAPORKAN.**
- Tiga baris: Potret masalahnya · Kirim lewat aplikasi · Pantau sampai selesai
- Tiga ikon: Cukup dari ponsel · Lokasi otomatis · Ada bukti penyelesaian
- Footer: LAPOR BULUKUMBA — Dinas Komunikasi dan Informatika Kabupaten Bulukumba

---

## 9. Ukuran Keluaran

| Kebutuhan | Rasio | Parameter |
|---|---|---|
| Infografis presentasi | 16:9 | `--ar 16:9` |
| Unggahan Instagram | 4:5 | `--ar 4:5` |
| Story / status WhatsApp | 9:16 | `--ar 9:16` |
| Poster cetak A3/A4 | 3:4 | `--ar 3:4`, lalu perbesar dengan upscaler |
| Spanduk | 3:1 | `--ar 3:1` |

---

## 10. Alur Kerja yang Disarankan

1. Buat gambar **Jalur A** (rangka kosong) di Midjourney atau Flux.
2. Unduh, lalu buka di **Canva** atau PowerPoint.
3. Tulis seluruh teks dan angka sendiri memakai satu jenis huruf — disarankan Poppins, Inter, atau Plus Jakarta Sans.
4. Warna teks: judul `#06315C`, isi `#15212E`, aksen `#C98600`.
5. Tempelkan lambang resmi Kabupaten Bulukumba dari berkas resmi Pemkab — **jangan pernah dibuat AI.**
6. Periksa ulang seluruh angka terhadap dasbor sebelum disebarkan.

---

## 11. Kesalahan yang Harus Dihindari

| Jangan | Sebabnya |
|---|---|
| Membiarkan AI menulis angka statistik | Model mengarang angka — fatal bila dipakai di dokumen resmi |
| Meminta AI membuat lambang daerah | Lambang resmi tidak boleh direka atau dimodifikasi |
| Memakai foto orang hasil AI pada dokumen resmi | Berisiko wajah tampak janggal dan mengurangi kredibilitas; lebih baik ilustrasi vektor |
| Menyebarkan hasil tanpa memeriksa ejaan | Kesalahan ejaan pada media resmi Dinas sulit ditarik kembali |
| Mencampur banyak jenis huruf | Terlihat tidak profesional. Satu keluarga huruf saja |
| Terlalu banyak isi dalam satu infografis | Infografis yang baik hanya menyampaikan satu gagasan |
