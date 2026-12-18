# Review & Rekomendasi Landing Page — Robopanda Robotic

> Dokumen ini berisi audit landing page saat ini, temuan, saran perbaikan, usulan struktur
> halaman baru, daftar referensi website, dan contoh nyata (`landing-proposal.html`).
>
> **Ringkasan satu kalimat:** `index.html` saat ini adalah *dashboard aplikasi* (untuk siswa
> login), **bukan** *landing page* (untuk calon orang tua/siswa). Yang dibutuhkan adalah
> lapisan "etala" pemasaran di depan aplikasi, atau mengubah `index.html` menjadi landing page
> sungguhan dengan hero, penawaran, bukti sosial, dan CTA.

---

## 1. Apa yang sebenarnya ada di repo sekarang

| Elemen | Kondisi saat ini | Catatan |
|---|---|---|
| `index.html` | Shell SPA: header (logo + tombol Login) + nav pills (Home, Kurikulum, Rekap, Tools) + `<main id="app-content">` + modal login + footer Instagram | Halaman "utama" tapi isinya diisi modul |
| `modules/explorer-module.js` | Isi beranda: sambutan "Jelajahi Misi Robotik 🤖", kotak cari, tab level, section **Misi Aktif (LIVE)** kartu geser horizontal, lalu baris per level | Ini inti tampilan yang dilihat pengunjung |
| `assets/css/style_explorer.css` | Sistem desain "Playful Premium": palet hijau (`#2ecc71`), font `Fredoka One` + `Roboto`, radius besar, shadow lembut, emoji | Fondasi visual bagus, konsisten |
| Data | Semua konten (level, misi, galeri) diambil dari **Supabase** saat halaman dimuat | Tidak ada konten statis → kalau DB gagal/lambat, halaman kosong |
| `learning.html`, `scratch/` | Halaman belajar mandiri & proyek Scratch (desain oranye/biru terpisah) | Brand visual belum seragam dengan beranda hijau |

**Kesimpulan inti:** beranda kamu dirancang sebagai *produk* (aplikasi siswa), padahal khalayak
pengunjung pertama kali adalah **calon orang tua/siswa yang belum tahu Robopanda itu apa**.
Landing page harus menjawab 3 pertanyaan dalam 5 detik pertama:

1. **Ini tentang apa?** (robotik untuk anak)
2. **Kenapa harus Robopanda?** (kurikulum berjenjang, guru, hasil karya nyata)
3. **Apa langkah saya selanjutnya?** (Daftar / Trial / Konsultasi via WhatsApp)

Saat ini ketiga hal itu **belum terlihat di atas layar (above the fold)**.
