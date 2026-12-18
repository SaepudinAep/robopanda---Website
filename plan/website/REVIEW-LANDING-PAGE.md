# Review & Rekomendasi Landing Page — Robopanda Robotic

> Dokumen ini berisi audit landing page saat ini, temuan, saran perbaikan, usulan struktur
> halaman baru, daftar referensi website, dan contoh nyata (`landing-proposal.html`).
>
> **Status saat ini:** landing page statis sudah berada di `index.html`; aplikasi siswa tetap
> tersedia di `app.html`, dan shell sebelumnya diarsipkan di `old/index.html`. Audit di bawah
> menjelaskan masalah awal serta rekomendasi lanjutan. Landing dan aplikasi masih diberi `noindex`
> sampai konten dan rilis disetujui.

---

## 1. Apa yang sebenarnya ada di repo sekarang

| Elemen | Kondisi saat ini | Catatan |
|---|---|---|
| `index.html` | Landing page statis dengan hero, program, pengalaman belajar, FAQ, dan CTA WhatsApp | Tidak membaca Supabase; metadata masih `noindex` selama tahap peninjauan |
| `app.html` | Shell SPA dengan nav pills, modal login, dan loader `assets/js/index.js` | Entry point untuk siswa dan empat modul aplikasi |
| `modules/explorer-module.js` | Isi beranda: sambutan "Jelajahi Misi Robotik 🤖", kotak cari, tab level, section **Misi Aktif (LIVE)** kartu geser horizontal, lalu baris per level | Ini inti tampilan yang dilihat pengunjung |
| `assets/css/style_explorer.css` | Sistem desain "Playful Premium": palet hijau (`#2ecc71`), font `Fredoka One` + `Roboto`, radius besar, shadow lembut, emoji | Fondasi visual bagus, konsisten |
| Data | Semua konten (level, misi, galeri) diambil dari **Supabase** saat halaman dimuat | Tidak ada konten statis → kalau DB gagal/lambat, halaman kosong |
| `learning.html`, `scratch/` | Halaman belajar mandiri & proyek Scratch (desain oranye/biru terpisah) | Brand visual belum seragam dengan beranda hijau |

**Kesimpulan kondisi sebelum migrasi:** beranda dirancang sebagai *produk* (aplikasi siswa), padahal khalayak
pengunjung pertama kali adalah **calon orang tua/siswa yang belum tahu Robopanda itu apa**.
Landing page harus menjawab 3 pertanyaan dalam 5 detik pertama:

1. **Ini tentang apa?** (robotik untuk anak)
2. **Kenapa harus Robopanda?** (kurikulum berjenjang, guru, hasil karya nyata)
3. **Apa langkah saya selanjutnya?** (Daftar / Trial / Konsultasi via WhatsApp)

Saat ini ketiga hal itu **belum terlihat di atas layar (above the fold)**.

---

## 2. Temuan (kekuatan + masalah)

### ✅ Yang sudah bagus (pertahankan)
- **Sistem desain rapi** berbasis design tokens (warna, spasi, radius, shadow, transisi) — mudah dikembangkan.
- **Identitas visual kuat & ramah anak**: hijau, maskot panda, emoji level (🧩 ⚙️ 🤖), font `Fredoka One` yang playful.
- **Kurikulum berjenjang** (Kiddy → Beginner → Robotic) sudah jadi diferensiasi yang oke — sayangnya belum dijual sebagai "program".
- **Ada bukti karya** (galeri/misi) — aset kepercayaan yang sangat berharga untuk orang tua.
- Sudah ada perhatian aksesibilitas dasar (`aria-label`, focus-visible, prefers-reduced-motion).

### ⚠️ Masalah utama (kenapa terasa "belum seperti landing page")
1. **Tidak ada hero / value proposition.** Yang paling menonjol hanya sapaan + kolom pencarian. Pengunjung baru tidak tahu jualannya apa.
2. **Tidak ada CTA konversi yang jelas.** Satu-satunya aksi adalah "Login Siswa" (untuk siswa lama). Tidak ada "Daftar", "Coba Gratis", atau "Konsultasi WhatsApp".
3. **Menu internal membingungkan pengunjung.** Tab **Rekap** dan **Kurikulum** adalah fitur aplikasi yang di-*role-gate*; untuk tamu ini jadi *clutter* yang tidak relevan.
4. **Tidak ada bukti sosial (social proof).** Belum ada testimoni orang tua, logo sekolah mitra, jumlah siswa, penghargaan, atau rating.
5. **Konten sepenuhnya bergantung database.** Tidak ada blok statis → **buruk untuk first impression & SEO** (crawler/JS gagal = halaman kosong).
6. **SEO tipis.** Meta basic saja; belum ada `canonical`, `sitemap.xml`, `robots.txt`, dan **structured data** (`EducationalOrganization`, `Course`). `og:url` masih typo: `robopanda-educasi.id` (mestinya konsisten).
7. **Performa & CLS.** Load banyak query Supabase berantai (waterfall) + Font Awesome penuh + skeleton→konten (layout shift). Untuk pengunjung pertama ini terasa lambat.
8. **Konsistensi brand.** `learning.html`/`scratch` memakai oranye & biru, beda dari beranda hijau.
9. **Navigasi kartu horizontal** menyembunyikan konten (butuh swipe) — kurang ideal untuk pengunjung baru di desktop.
10. **Belum ada halaman pendukung wajib**: Tentang/Profil, Program & Harga, Jadwal/Lokasi, Kontak, FAQ, Kebijakan Privasi.

---

## 3. Struktur yang disarankan (blueprint landing page)

Urutan section ini terbukti menaikkan konversi pada bisnis edukasi. Lihat implementasi
persisnya di **`landing-proposal.html`**.

```
1. NAVBAR sticky        → Logo + Program + Cara Belajar + Galeri + Testimoni + FAQ
                          + tombol [Masuk] (ke aplikasi) + [Konsultasi] (WhatsApp)
2. HERO (above fold)    → Eyebrow + Headline manfaat + subheadline + 2 CTA
                          + visual maskot/robot + microcopy kepercayaan
3. TRUST BAR / STATS    → "500+ siswa • 3 jenjang • 120+ karya • 4.9/5"
4. PROGRAM / JENJANG    → 3 kartu: Kiddy, Beginner, Robotic (usia, capaian, CTA)
5. CARA BELAJAR         → 4 langkah: Konsultasi → Trial → Belajar per jenjang → Pameran Karya
6. GALERI HASIL KARYA   → grid karya siswa (social proof visual) + "Lihat semua"
7. KENAPA ROBOPANDA    → 4 keunggulan (kurikulum, guru, kelas kecil, sertifikat)
8. TESTIMONI            → 3 kutipan orang tua/siswa
9. FAQ                  → accordion (biaya, usia, lokasi, jadwal, coba gratis)
10. CTA PENUTUP         → blok konversi besar + WhatsApp + Daftar
11. FOOTER              → logo, tautan, kontak, sosial, legal
```

**Aturan praktis:**
- Maksimal **1 pesan utama** per section; 1 aksi utama (WhatsApp/Daftar) diulang 3–4 kali.
- **Semua konten kunci harus ada versi statisnya** (headline, program, testimoni) supaya tetap tampil walau Supabase lambat.
- **Pisahkan dua audiens:** pengunjung baru (landing) vs siswa lama (aplikasi). Tombol "Masuk" mengarah ke `app.html`; jangan jadikan dashboard sebagai beranda pemasaran.

---

## 4. Saran perbaikan konkret

### Prioritas tinggi (impact besar, cepat)
- **Tambah hero + CTA konversi** (WhatsApp + form minat). Ini perubahan terbesar.
- **Tambahkan social proof**: 3 testimoni, statistik, logo sekolah mitra.
- **Sediakan konten statis fallback** untuk headline & program agar tidak bergantung DB.
- **Perbaiki SEO**: `canonical`, `og:url` yang benar, `sitemap.xml`, `robots.txt`, JSON-LD `EducationalOrganization` + `Course`.
- **Pisahkan "Masuk"** menjadi tombol sekunder; jadikan "Konsultasi/Daftar" tombol utama.

### Prioritas sedang
- **Seragamkan brand** `learning.html` & `scratch/` ke palet hijau + `Fredoka/Roboto`.
- **Pisahkan CSS** per halaman (landing vs aplikasi) agar tidak saling bentrok.
- **Ganti kartu horizontal** menjadi grid responsif di desktop untuk penemuan konten.
- **Lazy-load gambar** galeri + `loading="lazy"`, optimalkan Cloudinary (`f_auto,q_auto` — sudah ada helper).

### Prioritas jangka panjang
- **Halaman terpisah**: Tentang, Program & Harga, Jadwal & Lokasi, Kontak, FAQ, Kebijakan Privasi.
- **Analytics & A/B test** headline/CTA (GA4 / Plausible).
- **Blog/edukasi** untuk SEO (artikel "manfaat robotik untuk anak", dll).
- **Form pendaftaran** terhubung Supabase (`leads` table) + notifikasi email/WA.

---

## 5. Referensi website yang WAJIB dijadikan acuan

### A. Kompetitor / sejenis di Indonesia (contoh nyata model bisnis)
| Website | Pelajari apa |
|---|---|
| https://kodingnext.com | Struktur landing sekolah coding/robotik anak: hero, program, jadwal trial, testimoni — sangat relevan |
| https://timedoor.net | Cara menjual kelas coding/robotik ke orang tua + CTA trial |
| https://www.algorithmics.id | Kurikulum berjenjang & penjelasan program yang jelas |
| https://codepolitan.com | Layout edukasi teknologi, kategori & CTA |
| https://www.ruangguru.com | Kejelasan value proposition, CTA "Coba Gratis", trust bar |
| https://www.zenius.net | Copywriting manfaat & segmentasi audiens |
| https://sekolah.mu | Desain ramah orang tua, program berjenjang |
| https://www.kelaspintar.id | Struktur produk edukasi & paket |

### B. Robotik/STEM anak kelas dunia (desain & messaging)
| Website | Pelajari apa |
|---|---|
| https://www.makewonder.com | "Playful premium" untuk robotik anak — hero ceria, produk, kurikulum |
| https://sphero.com | Landing produk bersih, benefit-driven, CTA jelas |
| https://makeblock.com | Showcase produk robotik + edukasi, galeri proyek |
| https://ozobot.com | Penjelasan jenjang (K–12) & pembelajaran bertahap |
| https://edu.lego.com | Struktur kurikulum per usia & "learning through play" |
| https://kubo.education | Robotik untuk usia dini, tone ramah guru/orang tua |
| https://www.tynker.com | Gamifikasi belajar anak + dashboard progres |
| https://code.org | Onboarding & aksesibilitas kelas dunia |

### C. Playful & gamified learning (untuk nuansa ceria tapi rapi)
| Website | Pelajari apa |
|---|---|
| https://www.duolingo.com | Gamifikasi, microcopy ramah, ilustrasi playful |
| https://www.khanacademy.org | Hirarki konten & aksesibilitas |
| https://scratch.mit.edu | Komunitas karya anak (inspirasi galeri hasil karya) |

### D. Inspirasi desain & konversi (best practice komposisi)
| Website | Pelajari apa |
|---|---|
| https://stripe.com | Hierarki visual, kejelasan CTA, tipografi |
| https://vercel.com | Hero bersih, kontras, performa |
| https://linear.app | Rapi, spacing, micro-interaction |
| https://land-book.com | Galeri contoh landing page per industri (cari: education, kids) |
| https://www.awwwards.com | Referensi visual premium |
| https://unbounce.com | Prinsip copywriting & CTA landing page |

> **Cara pakai referensi:** jangan jiplak mentah. Ambil (1) *struktur* dari kategori A,
> (2) *tone visual playful-premium* dari B & C, dan (3) *kualitas eksekusi* dari D.
> Cocokkan semua ke brand Robopanda (hijau + panda + Fredoka).


---

## 6. Contoh nyata — `landing-proposal.html`

Saya sudah membuat prototipe landing page lengkap dan **siap dibuka** (HTML + CSS inline,
tanpa build step, mengikuti brand & font yang sudah kamu pakai):

- **Cara buka:** klik dua kali `landing-proposal.html`, atau jalankan server statis lalu buka
  `http://localhost:PORT/landing-proposal.html`.
- Isinya sudah mengimplementasikan semua section di atas (navbar → hero → stats → program →
  cara belajar → galeri → keunggulan → testimoni → FAQ → CTA → footer).
- Tombol **"Masuk"** mengarah ke `app.html` (aplikasi siswa).
- Tombol **"Konsultasi"** mengarah ke WhatsApp (ganti nomornya di `href="https://wa.me/..."`).
- Responsif (mobile-first), aksesibel (semantic HTML, `aria`, focus state, reduced-motion).

### Langkah memakai prototipe ini di produksi
1. Buka `landing-proposal.html`, cek di HP & desktop.
2. Ganti data dummy: nomor WhatsApp, jumlah siswa, testimoni asli, logo sekolah mitra,
   dan gambar galeri (bisa ambil dari Supabase/Cloudinary).
3. Landing statis kini berada di **`index.html`**; dashboard siswa dipindahkan ke **`app.html`**.
4. Tambahkan `sitemap.xml`, `robots.txt`, dan JSON-LD.

---

## 7. Checklist rilis (definition of done)
- [ ] Hero menjelaskan produk dalam ≤ 7 kata + 1 subheadline.
- [ ] Ada ≥ 2 CTA konversi (WhatsApp & Daftar) yang terlihat di layar pertama.
- [ ] Ada social proof (statistik + testimoni + logo mitra).
- [ ] Konten kunci tampil walau Supabase gagal (ada versi statis).
- [ ] Lolos cek mobile (360px) & desktop (1440px).
- [ ] Lolos Lighthouse: Performance & Accessibility ≥ 90.
- [ ] `og:url` / `canonical` benar, ada `sitemap.xml` + `robots.txt` + JSON-LD.
- [ ] Brand `learning.html` & `scratch/` disamakan (opsional tapi disarankan).

---

## 8. Pengelolaan konten landing page dari Admin

### Kondisi yang ditemukan

Repo admin yang diperiksa adalah [`SaepudinAep/robotic---admin`](https://github.com/SaepudinAep/robotic---admin). Pemeriksaan dilakukan pada checkout lokal tanggal 2026-12-18; skema di repo merupakan snapshot dan perlu dicocokkan dengan database aktif.

- Aplikasi Admin memakai modul dinamis berdasarkan `menu_categories` dan `app_menus`. `modules/menu-manager.js` mengatur navigasi aplikasi, bukan isi halaman marketing.
- Sudah ada pola CRUD yang dapat dijadikan acuan, misalnya `modules/guru-materi.js` untuk materi/RPP dan modul galeri untuk mengelola media.
- Pada `schema.sql` yang diperiksa tidak ditemukan tabel CMS landing page seperti konten situs, program publik, FAQ, testimoni, atau `leads`.
- `landing-proposal.html` masih berupa prototipe statis. Usulan form `leads` pada dokumen ini belum berarti tabel dan alur inputnya sudah tersedia.

### Rancangan yang disarankan

1. Tambahkan modul khusus, misalnya **Konten Website**, ke sidebar Admin. Daftarkan route lewat mekanisme menu yang sudah ada dan gunakan kategori `admin_v2` atau `all`, sesuai filter kategori yang dibaca aplikasi Admin V2. Jangan menggunakan menu manager sebagai editor konten.
2. Mulai dari form konten yang diperlukan:
   - **Pengaturan halaman:** headline/subheadline hero, label dan tautan CTA, nomor WhatsApp, kontak, serta metadata SEO.
   - **Program:** nama/jenjang, rentang usia (setelah diverifikasi), deskripsi, capaian, urutan, dan status publikasi.
   - **FAQ dan testimoni:** tambah/edit, urutkan, simpan sebagai draft, dan publikasikan setelah ditinjau.
   - **Galeri pilihan:** gunakan media yang memang disetujui untuk publik. Jangan menyimpulkan bahwa status `is_published` saja berarti foto anak sudah mendapat izin khusus untuk landing page.
3. Pisahkan **data konten publik** dari **data calon pendaftar**. Form konsultasi dapat menulis ke tabel `leads` yang dibuat khusus; jangan campur data kontak orang tua dengan tabel konten yang dibaca publik.
4. Sediakan pratinjau sebelum publikasi, validasi input, status draft/published, urutan tampilan, serta informasi siapa yang mengubah atau memublikasikan konten. Batasi pengelolaan konten ke role yang ditetapkan, misalnya `super_admin`.
5. Landing page hanya membaca konten yang sudah dipublikasikan dan tetap memiliki fallback statis bila Supabase gagal. Atur serta uji RLS: pengunjung publik tidak boleh membaca `leads` atau draft, dan aturan akses tidak boleh hanya bergantung pada penyembunyian menu di browser.
6. Untuk `leads`, simpan data seminimal mungkin, sediakan persetujuan privasi, validasi dan proteksi spam. Izin insert publik harus terbatas; pembacaan dan pengelolaan lead hanya untuk staf berwenang. Kirim notifikasi email/WhatsApp melalui layanan server-side, bukan dengan menyimpan secret di JavaScript browser.

### Urutan penerapan lintas repo

1. Sepakati field, pemilik konten, dan alur persetujuan.
2. Buat migrasi skema dan policy RLS yang ditinjau untuk tabel konten dan `leads`.
3. Buat modul input di repo Admin, lalu daftarkan menunya untuk Admin V2.
4. Hubungkan landing page ke data **published-only**, dengan fallback dan tampilan error yang jelas.
5. Uji perubahan konten, preview/publish, hak akses tiap role, pengiriman lead anonim, serta tampilan saat database tidak tersedia.

Rancangan tabel di atas adalah usulan baru, bukan fitur atau tabel yang sudah terverifikasi ada di repo Admin maupun database live. Jangan menerapkan migrasi ke production sebelum field, RLS, dan alur persetujuan disepakati.

---

*Dibuat sebagai bahan diskusi. Semua "data" di `landing-proposal.html` adalah contoh (placeholder)
dan harus diganti dengan data asli Robopanda sebelum dipublikasikan.*


