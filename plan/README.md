# Robopanda Website

Situs Robopanda untuk menampilkan karya robotik, materi belajar, kurikulum, galeri, dan rekap pembelajaran. Repo ini berisi situs statis berbasis HTML, CSS, dan JavaScript ES modules yang terhubung langsung ke Supabase; tidak ada backend aplikasi atau proses build lokal di repo.

> Dokumen ini merangkum struktur dan perilaku yang terlihat di source code repo. Data, konfigurasi, dan kebijakan Supabase yang aktif di production perlu diverifikasi langsung; [schema snapshot](database/schema.sql) dan laporan lama bukan bukti bahwa database live masih sama.

## Dokumentasi per area

| Area | Isi |
|---|---|
| [Database](database/) | Snapshot skema dan laporan studi Supabase. |
| [Modul](modules/) | Evaluasi Kurikulum dan audit Rekap Absensi. |
| [Website](website/) | Review, prototipe, dan rencana tindakan landing page. |
| [Legacy](legacy/README.md) | Keterangan arsip kode dan snapshot generasi lama. |

Dokumen ini menjadi indeks dokumentasi teknis dan usulan perbaikan. Simpan dokumentasi berikutnya di `plan/` pada folder area yang sesuai.

## Status singkat

| Area | Kondisi yang terlihat |
|---|---|
| Landing page | `index.html` berisi landing statis; saat ini masih meminta mesin pencari tidak mengindeksnya sampai konten disetujui. |
| Aplikasi siswa | `app.html` memuat SPA; menu dan modul tetap dimuat oleh `assets/js/index.js`. |
| Modul aplikasi | Explorer, Galeri, Kurikulum, dan Rekap Absensi berada di `modules/`. |
| Halaman belajar | `learning.html` dan halaman Scratch di `scratch/` adalah halaman HTML terpisah dari SPA. |
| Backend/data | Supabase Auth dan REST API diakses dari browser melalui client bersama. |
| Build dan tes | Tidak ada manifest package, konfigurasi build, linter, atau test runner di repo saat ini. |
| Arsip | `_legacy/` berisi kode/snapshot lama; bukan sumber aplikasi aktif. |

## Menjalankan secara lokal

1. Clone repo.
2. Jalankan server file statis dari root repo, lalu buka alamat localhost yang disediakan server. `index.html` adalah landing page dan `app.html` adalah aplikasi siswa. Jangan membuka `app.html` langsung dengan `file://`; aplikasi memakai ES modules dan meminta data dari layanan eksternal.
3. Pastikan konfigurasi Supabase di `assets/js/config.js` mengarah ke project yang memang disiapkan untuk lingkungan tersebut.

Tidak ada langkah `npm install`, build, atau migrasi database yang didefinisikan repo ini. Login dan fitur yang bergantung pada data memerlukan koneksi internet serta konfigurasi Supabase yang valid.

## Cara kerja aplikasi utama

1. `app.html` memuat `assets/js/index.js` sebagai ES module dan menyediakan kerangka aplikasi, navigasi, modal login, dan footer. Landing page statis di `index.html` tidak mengakses Supabase.
2. `assets/js/index.js` menampilkan menu statis sementara, memeriksa sesi Supabase, lalu mengambil `user_profiles` untuk profil pengguna yang login.
3. Menu dinamis dicoba dari `menu_categories` dan `app_menus`; beberapa menu aplikasi memiliki fallback statis.
4. Saat menu dipilih, loader melakukan dynamic import dari `modules/<route>.js` lalu memanggil fungsi `init(container, profile)` (Explorer juga menyediakan `initExplorer`).
5. `assets/js/config.js` membagikan satu client Supabase. `assets/js/utils.js` menyediakan `escapeHtml` untuk output HTML dinamis.

Penyaringan berdasarkan role di browser membantu mengatur tampilan, tetapi bukan pengganti otorisasi di database. Perlindungan data harus diberlakukan dan diuji di Supabase.

## Peta direktori dan file

| Lokasi | Peran |
|---|---|
| `index.html` | Landing page utama statis; tidak mengambil data dari Supabase. |
| `app.html` | Entry point SPA, shell UI, serta referensi versi cache script aplikasi. |
| `assets/js/index.js` | Inisialisasi sesi, menu, login/logout, navigasi, dan pemuat modul. |
| `assets/js/config.js` | URL dan publishable key Supabase, client bersama, serta konfigurasi upload Cloudinary. Publishable key memang dapat terlihat di browser; jangan menaruh secret/service-role key di sini. |
| `assets/js/utils.js` | Helper escaping HTML bersama. |
| `assets/css/style_explorer.css` | Stylesheet yang dipakai entry point SPA. |
| `assets/css/app-theme.css` | Penyeragaman visual shell aplikasi dan beberapa pola modul ke palet landing page. |
| `assets/css/landing.css`, `assets/js/landing.js` | Gaya, navigasi, dialog WhatsApp, dan interaksi landing page. |
| `modules/` | Implementasi modul aplikasi aktif. |
| `learning.html`, `scratch/` | Konten belajar mandiri dan beberapa proyek/tutorial Scratch di luar SPA. |
| [`database/schema.sql`](database/schema.sql) | Snapshot konteks struktur tabel. File ini sendiri memperingatkan bahwa urutan/constraint mungkin tidak valid untuk dijalankan sebagai SQL migrasi. |
| [`modules/EVALUASI-MODUL-KURIKULUM.md`](modules/EVALUASI-MODUL-KURIKULUM.md) | Evaluasi dan usulan pengembangan modul Kurikulum. |
| [`modules/EVALUASI-MODUL-REKAP-ABSENSI.md`](modules/EVALUASI-MODUL-REKAP-ABSENSI.md) | Audit modul Rekap Absensi, termasuk catatan implementasi dan risiko yang ditemukan saat audit. |
| [`modules/PANDUAN-MEMBUAT-MATERI.md`](modules/PANDUAN-MEMBUAT-MATERI.md) | Panduan field, format RPP, dan contoh SQL untuk menambah materi sekolah/private sesuai cara kerja modul Kurikulum (read-only). |
| [`modules/OVERVIEW-UPLOAD-FOTO-GALERI.md`](modules/OVERVIEW-UPLOAD-FOTO-GALERI.md) | Overview & kendala fitur upload foto galeri; modul galeri saat ini read-only dan belum ada jalur tulis. |
| [`modules/REVIEW-REKAP-ADMIN.md`](modules/REVIEW-REKAP-ADMIN.md) | Review modul rekap absensi panel admin (repo `SaepudinAep/robotic---admin`): temuan P0–P3, verifikasi index, dan rekomendasi perbaikan. |
| [`website/BRANDING-ASSETS.md`](website/BRANDING-ASSETS.md) | Pipeline aset branding (logo/favicon/OG): upload Cloudinary di admin, tabel `site_branding`, dan loader website. |
| [`database/LAPORAN-DATABASE-SUPABASE.md`](database/LAPORAN-DATABASE-SUPABASE.md) | Hasil studi database pada tanggal yang tercantum di dalam dokumen; angka dan statusnya bersifat snapshot. |
| [`website/REVIEW-LANDING-PAGE.md`](website/REVIEW-LANDING-PAGE.md) | Review kondisi landing page serta rekomendasi pengembangannya. |
| [`website/landing-proposal.html`](website/landing-proposal.html) | Prototipe landing page (contoh nyata) sesuai rekomendasi di atas. |
| [`website/ADMIN-KONTEN-WEBSITE.md`](website/ADMIN-KONTEN-WEBSITE.md) | Persiapan/blueprint bagian Admin: model data, RLS, modul admin, dan integrasi landing page. |
| [`database/migrations/`](database/migrations/README.md) | Migrasi SQL berurutan + rollback untuk tabel CMS landing page (usulan). |
| [`website/RENCANA-AKSI-LANDING-PAGE.md`](website/RENCANA-AKSI-LANDING-PAGE.md) | Checklist keputusan dan urutan kerja untuk Anda, AI agent Website, dan AI agent Admin. |
| [`_legacy/`](../_legacy/) | Arsip kode lama dan snapshot. Jangan jadikan sumber perubahan fitur aktif; lihat [catatan arsip](legacy/README.md). |
| `explorer.html` | URL lama yang mengalihkan pengguna ke aplikasi siswa di `app.html`. |
| `old/index.html` | Arsip shell aplikasi lama, diberi `noindex`; bukan entry point aktif. |
| `CNAME` | Nama domain kustom untuk hosting statis. |

## Modul aplikasi

| Modul | Fungsi utama yang tampak di source |
|---|---|
| `modules/explorer-module.js` | Beranda penjelajahan misi: daftar level, misi terbaru, kartu materi, pencarian, dan modal detail. |
| `modules/gallery-module.js` | Galeri media berdasarkan sesi/kelas atau group, dengan konteks sekolah/private dan filter semester untuk data sekolah. |
| `modules/kurikulum-module.js` | Tampilan read-only tiga tab: Silabus, Lesson Plan, dan On Progress; memiliki filter/pencarian serta tampilan cetak. |
| `modules/rekap-absensi-module.js` | Rekap read-only untuk absensi dan materi terajarkan; mendukung konteks sekolah/private, rentang sesi, dan siklus billing. |

Modul menggunakan tabel Supabase yang sesuai domain, antara lain `levels`, `sub_levels`, `materi`, `materi_private`, `pertemuan_kelas`, `pertemuan_private`, `attendance`, `attendance_private`, dan `gallery_contents`. Lihat [snapshot skema](database/schema.sql) untuk relasi yang terdokumentasi.

## Hal yang perlu diperhatikan

1. **Verifikasi keamanan data sebelum mengandalkan pembatasan role.** [Audit Rekap Absensi](modules/EVALUASI-MODUL-REKAP-ABSENSI.md) dan [laporan Supabase](database/LAPORAN-DATABASE-SUPABASE.md) mencatat risiko kebijakan RLS pada data private/profil. [Snapshot skema](database/schema.sql) tidak mendefinisikan kebijakan RLS. Ini temuan dari snapshot audit dan file repo, bukan konfirmasi kondisi live hari ini. Periksa ulang RLS dan akses anonim di Supabase; jangan menganggap filter UI sebagai perlindungan.
2. **Sebagian tautan belajar tampak mengarah ke file yang tidak ada di repo.** Contohnya halaman `learning.html` merujuk ke beberapa halaman kursus yang tidak terlacak, dan daftar proyek di `scratch/scratch.html` mencantumkan halaman detail yang tidak tersedia. `scratch/stickman.html` juga merujuk ke direktori gambar yang tidak ada di inventaris repo.
3. **Versi cache aplikasi tersebar di dua tempat.** `app.html` memiliki query versi untuk script utama, sementara `assets/js/index.js` memiliki `APP_VERSION` untuk dynamic import modul. Perubahan aplikasi perlu memastikan keduanya terbarui agar browser tidak memakai bundle lama.
4. **Snapshot skema bukan jalur migrasi yang aman.** File [schema.sql](database/schema.sql) menyebut dirinya sebagai konteks saja; perubahan database sebaiknya dilakukan lewat migrasi SQL berurutan yang diuji, bukan dengan menjalankan snapshot ini langsung.
5. **Tidak ada pemeriksaan otomatis yang dikonfigurasi.** Belum ada cara standar di repo untuk menjalankan lint, test, atau validasi tautan/build.
6. **Dokumen audit adalah snapshot bertanggal.** Temuan data, jumlah baris, konfigurasi, dan keadaan produksi di dokumen lama harus diverifikasi ulang sebelum dipakai untuk keputusan atau menjalankan perubahan.

## Usulan perbaikan bertahap

### Prioritas 0 — Keamanan dan data

- Audit RLS/policy untuk semua tabel yang dapat diakses dari browser, terutama profil pengguna, siswa, kelas private, absensi, pertemuan, dan media. Uji akses menggunakan anon, siswa, guru, PIC, serta admin.
- Tinjau secret di Supabase dan Cloudinary. Publishable key boleh berada di client sesuai model Supabase, tetapi service-role key, API secret, atau kredensial berhak tinggi tidak boleh dikirim ke browser. Batasi field yang boleh dibaca dari tabel konfigurasi sensitif.
- Simpan perubahan skema sebagai migrasi yang bisa ditinjau, diterapkan berurutan, dan di-rollback atau dipulihkan.

### Prioritas 1 — Keandalan penggunaan

- Perbaiki tautan halaman belajar yang belum tersedia: buat kontennya, atau sembunyikan/nonaktifkan tautan sampai siap.
- Satukan pengelolaan versi cache agar script entry point dan dynamic import selalu memakai versi rilis yang sama.
- Tambahkan validasi tautan lokal dan smoke test sederhana untuk halaman utama serta inisialisasi tiap modul.
- Tampilkan pesan kegagalan yang jelas saat autentikasi, pemuatan profil, menu, atau modul gagal; hindari pesan generik yang menyamarkan penyebab.

### Prioritas 2 — Kualitas dan pemeliharaan

- Tambahkan format/lint dan tes ringan tanpa mengubah situs statis menjadi proses build yang lebih rumit dari kebutuhan.
- Lengkapi metadata kurikulum (`sub_level_id`, `order_index`, capaian, dan konten RPP) serta rapikan duplikasi/penamaan melalui perubahan data yang ditinjau admin. Detail temuan awal ada di [evaluasi Kurikulum](modules/EVALUASI-MODUL-KURIKULUM.md).
- Tingkatkan aksesibilitas keyboard/ARIA untuk tab, accordion, modal, dan tabel panjang; pastikan tampilan responsif serta kontras memadai.
- Pisahkan style per halaman secara bertahap dan hapus aset yang benar-benar tidak dipakai hanya setelah referensi silang diverifikasi.
- Perbarui dokumentasi audit ketika kondisi kode atau database berubah, dan cantumkan tanggal pemeriksaan serta batasan sumber datanya.

## Panduan kontribusi ringkas

- Ubah modul aktif di `modules/`, helper bersama di `assets/js/`, dan shell aplikasi di `app.html`/`assets/js/index.js`. Landing page berada di `index.html`.
- Pertahankan `escapeHtml` saat menampilkan teks dari database ke `innerHTML`.
- Jangan mengandalkan pengecekan role di client sebagai kontrol akses data.
- Jangan mengedit `_legacy/` untuk mengubah perilaku produk.
- Sebelum rilis, periksa perubahan dan tautan lokal, uji alur login/guest serta tiap modul yang terdampak, lalu pastikan versi cache sudah sesuai.
