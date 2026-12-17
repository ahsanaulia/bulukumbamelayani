# Prompt AI Image Generator — Slide Presentasi "Lapor Bulukumba"

Dokumen ini berisi prompt siap tempel untuk membuat **latar dan ilustrasi slide** presentasi Lapor Bulukumba.

---

## 0. Baca ini dulu — cara memakai yang benar

**Masalah utama AI image generator adalah teks.** Sebagian besar model masih salah mengeja, apalagi bahasa Indonesia. Karena itu strategi yang dipakai di sini:

| Kebutuhan | Alat yang tepat | Cara |
|---|---|---|
| Latar slide, ilustrasi, ikon, adegan | Midjourney, Imagen, Flux, Stable Diffusion | Minta **tanpa teks sama sekali**, lalu tulisan ditambahkan sendiri di PowerPoint/Canva |
| Slide yang sudah ada tulisannya | Gemini (Nano Banana), GPT Image, Ideogram | Model ini paling kuat merender teks; tetap periksa ejaannya satu per satu |
| Diagram alur, bagan, grafik | **Jangan pakai AI image** | Buat di PowerPoint atau Canva — AI akan mengarang label dan angka |

**Aturan emas:** angka, nama OPD, dan istilah teknis **jangan pernah** dititipkan ke AI image generator. Tulis sendiri.

---

## 1. Blok Gaya Dasar (Style Anchor)

Tempelkan blok ini di **akhir setiap prompt** agar seluruh slide terlihat satu keluarga.

```
STYLE: modern Indonesian government digital-service design, clean and professional,
generous negative space, soft depth, subtle grain.
COLOR PALETTE (strict): deep navy #06315C, primary blue #0B4F8F, bright blue #1877C7,
pale blue #E4EFFA, gold accent #EFA80B, warm gold #C98600, off-white #F3F6FA.
LIGHTING: soft directional daylight, gentle long shadows.
COMPOSITION: 16:9 presentation slide, main subject on the right two thirds,
large empty area on the left for headline text.
QUALITY: high detail, crisp edges, editorial quality, no clutter.
--ar 16:9 --style raw --v 6.1
```

**Negative prompt (untuk model yang mendukungnya):**

```
no text, no letters, no words, no typography, no watermark, no logo, no signature,
no distorted hands, no extra fingers, no gibberish writing, no fake UI text,
no stock-photo cheesiness, no oversaturated colors, no dark dystopian mood,
no western suburban houses, no snow
```

---

## 2. Prompt per Slide

### Slide 1 — Sampul

```
Wide cinematic hero image for a government mobile application launch.
A calm coastal Indonesian regency at golden hour seen from a gentle elevation:
red-tile roofs, coconut palms, a winding asphalt road, distant blue hills,
and a sliver of sea on the horizon. In the lower right foreground, slightly
out of focus, a hand holds a modern smartphone whose screen glows soft blue —
screen content abstract and blurred, no readable interface.
Mood: hopeful, orderly, dignified public service.
Leave the entire left half almost empty sky for a title overlay.

[TEMPEL BLOK GAYA DASAR]
```

**Teks yang Anda tulis sendiri di atas gambar:**
- LAPOR BULUKUMBA
- Sistem Pengaduan Masyarakat Terpadu Kabupaten Bulukumba
- Dinas Komunikasi dan Informatika · 2026

---

### Slide 2 — Masalah: aduan yang tercecer

```
Conceptual editorial illustration, flat vector style with subtle gradients.
A single worried Indonesian citizen stands at the center-left holding a phone.
Around them, chaotic scattered paper notes, floating speech bubbles and
message balloons drift away in many directions and dissolve into nothing —
none of them reach the government office building drawn small in the far
upper right. Broken dotted lines show the failed paths.
Mood: quiet frustration, disorder, messages getting lost.
Speech bubbles must be completely EMPTY — no letters inside.

[TEMPEL BLOK GAYA DASAR]
```

**Teks Anda:** "Aduan tercecer di banyak pintu"

---

### Slide 3 — Masalah: tidak ada bukti

```
Split conceptual illustration, flat vector style.
Left half: a broken water pipe flooding a village street in an Indonesian
regency, muddy puddle, worried neighbours in the background — rendered in
full color. Right half: the exact same scene but drawn as a faded grey ghost
outline, almost erased, with a large empty photo frame placeholder and an
empty map pin outline floating over it.
Meaning: the problem is real, but there is no evidence and no location record.

[TEMPEL BLOK GAYA DASAR]
```

**Teks Anda:** "Tidak ada foto. Tidak ada titik lokasi. Tidak ada bukti."

---

### Slide 4 — Masalah: tidak ada angka kinerja

```
Conceptual illustration, flat vector with soft gradients.
A government official in neat batik shirt sits at a desk facing a large
dashboard screen that is completely blank pale grey — empty charts with
no bars, empty pie with no slices, empty table rows. The official rests
their chin on one hand, thinking. Behind them a window shows a bright
Indonesian coastal town.
Charts must be entirely EMPTY — no numbers, no labels, no text anywhere.

[TEMPEL BLOK GAYA DASAR]
```

**Teks Anda:** "Kinerja dinilai dengan kesan, bukan angka"

---

### Slide 5 — Solusi: satu pintu

```
Clean conceptual illustration, isometric flat vector style.
Many small glowing blue dots representing citizens across a stylised
regency map converge into a single wide bright funnel, and out of the
funnel a single orderly beam of light splits neatly into several distinct
coloured streams, each flowing into its own small modern government office
building. Everything is calm, symmetrical and organised — the opposite of chaos.
No text or labels anywhere.

[TEMPEL BLOK GAYA DASAR]
```

**Teks Anda:** "Satu pintu masuk → langsung ke OPD yang berwenang"

---

### Slide 6 — Warga melapor

```
Warm documentary-style illustration, semi-realistic flat vector.
A young Indonesian woman in casual clothes and hijab stands on a village
street, holding up her smartphone to photograph a broken water pipe
spilling onto the road. Morning light, palm trees, a low concrete fence,
a red-roofed house behind her. A soft glowing map pin floats above the
pipe, and a faint blue circle radiates from her phone showing GPS capture.
Her expression is calm and determined, not angry.
The phone screen is a soft blue glow only — no readable interface, no text.

[TEMPEL BLOK GAYA DASAR]
```

**Teks Anda:** "Langkah 1 — Warga memotret dan mengirim"

---

### Slide 7 — OPD menerima secara langsung

```
Modern office interior illustration, flat vector with soft depth.
Two Indonesian civil servants in neat uniform sit at a desk in a bright
government office. On the desk a laptop displays an abstract dashboard —
coloured rectangles and circular shapes only, no readable content. Above
the laptop a bright notification bell icon glows gold with radiating
sound waves, signalling something has just arrived in real time.
One officer points at the screen, the other reaches for a phone.
Mood: alert, responsive, professional. No text anywhere.

[TEMPEL BLOK GAYA DASAR]
```

**Teks Anda:** "Langkah 2 — OPD berbunyi seketika, lalu menugaskan petugas"

---

### Slide 8 — Petugas di lapangan

```
Semi-realistic illustration, warm daylight.
An Indonesian field technician in a blue work uniform, safety helmet and
gloves kneels beside a repaired water pipe on a village road. His toolbox
is open beside him. With one hand he holds a smartphone up to photograph
the completed repair. A soft glowing map pin floats above the work spot.
In the background a woman watches from her gate, arms relaxed, satisfied.
Golden hour light, dust in the air, honest working atmosphere.
The phone screen is a soft glow only — no readable interface, no text.

[TEMPEL BLOK GAYA DASAR]
```

**Teks Anda:** "Langkah 3 — Petugas mengerjakan dan mengirim bukti"

---

### Slide 9 — Warga menerima kabar

```
Intimate warm illustration, flat vector semi-realistic.
Close-up of an Indonesian woman's hands holding a smartphone in a modest
home interior, afternoon light through a window. A soft green glow and a
gentle checkmark-shaped light burst emanate from the phone — abstract,
not a literal UI. Her posture reads relief and satisfaction.
No readable screen content, no text anywhere.

[TEMPEL BLOK GAYA DASAR]
```

**Teks Anda:** "Langkah 4 — Aduan selesai, warga menerima bukti"

---

### Slide 10 — Dasbor pimpinan

```
Modern executive briefing room illustration, isometric flat vector.
A large wall-mounted display shows an abstract analytics dashboard:
coloured bar shapes, a donut chart, and a stylised map of a coastal
regency dotted with glowing location pins — all purely geometric,
no numbers and no labels. A female government leader in elegant batik
stands facing the screen with two staff members beside her.
Confident, calm, authoritative atmosphere. Blue and gold palette.
Absolutely no text, no numbers, no readable labels.

[TEMPEL BLOK GAYA DASAR]
```

**Teks Anda:** angka dan judul grafik Anda tulis sendiri di atasnya, atau **cukup pakai tangkapan layar dasbor asli** — jauh lebih meyakinkan daripada ilustrasi.

---

### Slide 11 — Keamanan dan kedaulatan data

```
Conceptual illustration, clean flat vector, isometric.
A translucent glowing blue shield stands at the center. Behind it, a
stacked database cylinder made of soft glass. Around the shield, several
separate sealed glass compartments float, each holding a different small
coloured government building — visually isolated from one another, no
connecting lines between them. One golden key hovers above the whole
arrangement.
Meaning: data separated per agency, protected, and owned by one authority.
Calm and reassuring, not military or aggressive. No text anywhere.

[TEMPEL BLOK GAYA DASAR]
```

**Teks Anda:** "Kewenangan dijaga basis data · Data milik Pemkab Bulukumba"

---

### Slide 12 — Status pekerjaan

```
Clean minimal conceptual illustration, flat vector.
A horizontal path of stepping stones crossing calm shallow water from
left to right. The first seven stones are solid, warm and lit, with soft
gold light; the last three stones are translucent blue outlines, not yet
solid. A small stylised smartphone rests on the seventh stone.
Meaning: most of the journey is complete, a few steps remain.
Wide empty sky above for text. No text anywhere in the image.

[TEMPEL BLOK GAYA DASAR]
```

**Teks Anda:** daftar "Sudah selesai" dan "Tahap berikutnya"

---

### Slide 13 — Ajakan uji coba

```
Optimistic wide illustration, semi-realistic flat vector.
A diverse group of Indonesian people — a young woman with a phone, an
elderly farmer, a field technician in uniform, and two civil servants in
batik — stand together on a coastal road at sunrise, all facing the same
direction toward the light. Warm gold rim lighting on their shoulders.
Behind them a calm regency landscape with palm trees and distant hills.
Unity and shared purpose, not staged or artificial.
Leave the upper third mostly sky for text. No text anywhere in the image.

[TEMPEL BLOK GAYA DASAR]
```

**Teks Anda:** "Mohon dukungan uji coba terbatas — 2–3 OPD, 1 bulan"

---

### Slide 14 — Penutup / terima kasih

```
Quiet cinematic closing image.
A wide calm view of the Bulukumba coastline at blue hour: dark silhouette
of hills, a smooth sea reflecting the last warm light, a few distant
village lights beginning to glow along the shore. Deep navy sky occupying
the upper two thirds, entirely empty.
Peaceful, dignified, hopeful. Absolutely no people, no text, no objects.

[TEMPEL BLOK GAYA DASAR]
```

**Teks Anda:** "Terima kasih" + nama dan kontak Anda

---

## 3. Aset Pendukung

### 3.1 Latar polos untuk slide isi

```
Minimal abstract presentation background, 16:9.
Very soft gradient from off-white #F3F6FA at the top to pale blue #E4EFFA
at the bottom. A single thin gold #EFA80B diagonal line sweeps across the
lower right corner. A barely visible large circle outline in pale blue sits
off-canvas on the right edge. Extremely clean and quiet — 95% empty space.
Nothing else. No text, no icons, no objects.

--ar 16:9 --v 6.1
```

### 3.2 Set ikon menu aduan

Buat satu per satu, lalu potong latarnya.

```
A single flat vector line icon, 3px rounded stroke, primary blue #0B4F8F
with one small gold #EFA80B accent detail. Centered on a plain white square
background with generous padding. Simple, geometric, modern, no gradient,
no shadow, no text.
SUBJECT: [ganti sesuai kebutuhan]
```

Isi `SUBJECT` dengan salah satu:
`a dripping water pipe` · `a road with a pothole` · `a broken street lamp`
`a pile of garbage bags` · `a school building` · `a hospital cross`
`a fallen tree on a road` · `a flooded street` · `a bridge` · `a public market stall`

### 3.3 Bingkai mockup ponsel

```
A single modern smartphone shown at a slight three-quarter angle, floating
with a soft drop shadow on a plain #F3F6FA background. The screen is a
completely blank flat white rectangle — empty, ready to be replaced.
Clean product-shot style, no branding, no buttons visible, no text.

--ar 16:9 --v 6.1
```

Setelah gambar jadi, **tempelkan tangkapan layar aplikasi asli** ke area layar putih tersebut di PowerPoint atau Canva.

---

## 4. Susunan Deck yang Disarankan (30 menit)

| Slide | Isi | Sumber gambar |
|---|---|---|
| 1 | Sampul | Prompt Slide 1 |
| 2 | Pertanyaan pembuka: "Warga mengadu ke mana?" | Prompt Slide 2 |
| 3 | Tiga masalah | Prompt Slide 2–4 (tiga slide) |
| 4 | Gagasan: satu pintu | Prompt Slide 5 |
| 5 | Alur 4 langkah | **Buat sendiri** di PowerPoint |
| 6–9 | Empat langkah | Prompt Slide 6–9 |
| 10 | Peran Dinas Kominfo | Bagan buatan sendiri |
| 11 | DEMONSTRASI LANGSUNG | Slide penanda saja |
| 12 | Dasbor pimpinan | **Tangkapan layar asli** |
| 13 | Keamanan dan kedaulatan data | Prompt Slide 11 |
| 14 | Status pekerjaan | Prompt Slide 12 |
| 15 | Tiga permintaan dukungan | Latar polos 3.1 |
| 16 | Penutup | Prompt Slide 14 |

---

## 5. Kesalahan yang Harus Dihindari

| Jangan | Sebabnya |
|---|---|
| Meminta AI menulis "LAPOR BULUKUMBA" di gambar | Hampir pasti salah eja atau bentuk hurufnya aneh |
| Meminta AI membuat tangkapan layar aplikasi | Hasilnya UI palsu yang tidak sesuai aplikasi Anda — dan pejabat akan menyadarinya |
| Meminta AI membuat lambang Kabupaten Bulukumba | Lambang resmi tidak boleh direka. Pakai berkas resmi dari Pemkab |
| Memakai gambar orang bule atau rumah bergaya barat | Merusak kredibilitas di ruang rapat pemerintah daerah |
| Mencampur banyak gaya ilustrasi dalam satu deck | Terlihat tidak rapi. Pertahankan blok gaya dasar di setiap prompt |
| Warna terlalu terang atau neon | Tidak sesuai suasana kedinasan |
