# Rencana Aksi Pengembangan Landing Page Robopanda

Dokumen ini menjadi checklist persiapan dan urutan implementasi. Fokus awal adalah landing page di repo Website, pada folder pratinjau terpisah agar aplikasi siswa tetap aman. Pengembangan CMS atau fitur Admin akan Anda tugaskan secara terpisah kepada Cline.

## Tujuan

Membuat halaman yang dalam beberapa detik menjelaskan layanan Robopanda kepada orang tua/calon siswa, menampilkan bukti yang nyata, dan memberi langkah berikutnya yang mudah—tanpa merusak akses ke aplikasi siswa yang sudah ada.

Kondisi dan inspirasi saat ini dijelaskan di [review landing page](REVIEW-LANDING-PAGE.md), dengan contoh visual di [prototipe](landing-proposal.html). Prototipe adalah acuan untuk dibahas, bukan data final siap publikasi. Pratinjau awal dibuat di `../../landing-preview/`; `index.html` aplikasi siswa tetap tidak berubah.

## Keputusan yang perlu Anda siapkan

Sebelum implementasi, tentukan atau berikan informasi berikut. Jika belum yakin, minta agent memakai placeholder yang jelas dan jangan memublikasikan nilai rekaan.

- [x] **Alamat pratinjau:** halaman sementara berada di `/landing-preview/`; aplikasi siswa tetap di `/`. Tentukan alamat final sebelum mengganti entry point.
- [x] **Aksi awal pengunjung:** WhatsApp saja. Nomor yang diberikan pemilik ditampilkan dalam dialog setelah tombol kontak diklik.
- [ ] **Kontak tambahan:** konfirmasi akun sosial, email, lokasi, dan jam layanan sebelum menambahkannya.
- [ ] **Informasi program:** nama jenjang, usia/kelas yang sesuai, format belajar, durasi, lokasi/jadwal, capaian, dan informasi harga jika memang ingin dipublikasikan.
- [ ] **Bukti kepercayaan:** statistik yang sumbernya jelas, testimoni asli dengan izin, sekolah mitra yang boleh disebut, dan karya/foto yang disetujui untuk publikasi.
- [ ] **Kebijakan:** tautan atau kontak terkait privasi, terutama jika nantinya ada formulir yang meminta data orang tua/siswa.
- [ ] **Pemilik persetujuan:** siapa yang memeriksa isi, foto, tautan, dan perubahan sebelum dipublikasikan.

## Urutan kerja

### Tahap 1 — Siapkan konten dan batas scope (Anda)

1. Isi keputusan pada checklist di atas.
2. Kumpulkan teks, logo, gambar, dan kontak resmi dalam satu sumber yang mudah dibagikan kepada AI agent Website.
3. Tandai informasi mana yang belum pasti; jangan meminta agent mengarang statistik, testimoni, harga, usia program, atau klaim hasil.
4. Versi pratinjau memakai konten statis dan tombol WhatsApp saja. Ini memungkinkan desain ditinjau tanpa menunggu CMS Admin.

### Tahap 2 — Implementasikan landing page (AI agent Website)

Berikan tugas hanya pada repo Website, dengan scope yang disepakati:

1. Periksa entry point dan rute aplikasi saat ini sebelum mengubah URL. Jangan menimpa atau memutus dashboard siswa; pratinjau awal berada di folder terpisah.
2. Gunakan struktur di review/prototipe sebagai dasar: navigasi, hero dengan CTA, program, cara belajar, karya yang disetujui, keunggulan, FAQ, CTA penutup, dan footer.
3. Pertahankan identitas Robopanda yang sudah ada; fokus pada informasi, hirarki visual, mobile UX, aksesibilitas, dan performa. Jangan melakukan redesign halaman lain tanpa diminta.
4. Pastikan informasi penting tersedia sebagai HTML/konten statis agar halaman tetap berguna jika Supabase lambat atau tidak tersedia.
5. CTA pratinjau membuka dialog kontak; nomor tidak terlihat di halaman sampai tombol diklik. Jangan menambahkan formulir lead atau mengirim data pribadi ke database sebelum alur privasi dan penyimpanannya disepakati.
6. Pertahankan `noindex` pada pratinjau. Tambahkan canonical, Open Graph, dan structured data untuk halaman publik hanya setelah domain serta informasi faktual disetujui.
7. Minta agent menjaga tombol login, halaman aplikasi, serta link lama tetap berfungsi atau menyediakan redirect yang jelas.

### Tahap 3 — Tinjau sebelum publikasi (Anda)

- [ ] Periksa tampilan pada ponsel dan desktop.
- [ ] Pastikan orang baru dapat memahami apa itu Robopanda, manfaatnya, dan cara menghubungi dalam layar awal.
- [ ] Klik semua CTA, login aplikasi, tautan sosial, FAQ, dan tautan legal.
- [ ] Pastikan tidak ada placeholder, angka promosi, foto, atau testimoni yang belum disetujui.
- [ ] Minta perubahan bila teks terlalu umum, sulit dibaca, CTA tidak jelas, atau layout mengganggu navigasi aplikasi.
- [ ] Setujui konten dan rute final sebelum deploy.

### Tahap 4 — Tugas Admin terpisah (AI agent lain yang Anda pilih)

Setelah konten/field landing disepakati, tugaskan agent Admin di repo Admin saja. Minta agent tersebut untuk:

1. Menilai modul dan skema yang sudah ada sebelum menambahkan struktur baru.
2. Mengusulkan dan mengimplementasikan CMS minimum untuk konten yang benar-benar akan sering diubah, dengan validasi, urutan, status draft/published, dan pratinjau bila sesuai.
3. Memisahkan konten publik dari data calon pendaftar (`leads`); landing page tidak boleh bisa membaca lead atau draft.
4. Meninjau RLS/grants untuk akses publik dan role Admin. Jangan menganggap penyembunyian menu di browser sebagai otorisasi.
5. Tidak mengirim API secret/service-role credential ke browser. Tinjau pula temuan keamanan repo Admin yang sudah didokumentasikan sebelum menambah alur baru.
6. Menyediakan migrasi yang dapat ditinjau dan menjelaskan cara menguji/rollback; jangan menjalankannya di production tanpa persetujuan Anda.
7. Tidak mengubah repo Website, kecuali Anda secara khusus meminta integrasi lintas repo.

### Tahap 5 — Integrasi CMS (setelah CMS siap)

1. Sepakati kontrak data antara Website dan Admin: field, format, status publikasi, urutan, dan cara membaca konten.
2. Hubungkan Website hanya ke konten published yang memang bersifat publik; pertahankan fallback statis dan jangan pernah membaca tabel `leads` dari halaman publik.
3. Uji perubahan draft/publish, pengurutan, konten kosong, database gagal, serta akses anon dan role Admin.
4. Publikasikan hanya setelah verifikasi konten, izin aset, akses database, dan rute aplikasi selesai. `noindex` bukan akses kontrol dan bukan jaminan halaman tidak dapat dibuka lewat URL.

## Kriteria selesai versi awal

- Pratinjau landing page menjelaskan produk dan memiliki CTA yang berfungsi.
- Aplikasi siswa tetap dapat diakses melalui alamat yang disepakati; login lama tidak rusak.
- Layout dapat dipakai pada layar ponsel kecil dan desktop, dapat dinavigasi dengan keyboard, dan menghormati `prefers-reduced-motion`.
- Konten penting tidak hilang seluruhnya saat Supabase gagal.
- Gambar tidak menimbulkan layout shift besar dan dimuat dengan ukuran/format yang sesuai.
- Metadata dan tautan sosial mengarah ke domain yang benar.
- Pratinjau meminta mesin pencari tidak mengindeksnya; halaman ini tetap bukan halaman privat.
- Tidak ada klaim, foto, testimoni, atau data kontak yang belum diverifikasi.
- Perubahan diuji pada link/CTA dan dilaporkan dengan batasan yang belum dapat diuji sebelum rilis.

## Rekomendasi urutan paling praktis

1. Anda telah memilih pratinjau terpisah, CTA WhatsApp, dan memberikan nomor kontak; selanjutnya konfirmasi fakta program serta materi yang sudah mendapat izin.
2. AI agent Website mengerjakan landing page versi statis di `landing-preview/` dan menjaga aplikasi siswa tetap berjalan.
3. Anda meninjau dan menyetujui tampilan/konten.
4. Secara terpisah, Anda memberi Cline instruksi untuk CMS Admin dan pemeriksaan keamanannya.
5. Kedua repo diintegrasikan setelah field dan aturan publikasi Admin sudah stabil.

Dengan urutan ini, landing page dapat memberi manfaat lebih cepat; CMS menjadi tahap lanjutan untuk memudahkan pembaruan konten, bukan prasyarat peluncuran awal.
