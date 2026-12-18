# Rencana Aksi Landing Page Robopanda

Dokumen ini mencatat perubahan entry point dan langkah yang masih perlu dilakukan sebelum landing page dipublikasikan. Implementasi Website berada di repo ini; pekerjaan CMS Admin/Supabase tetap menjadi tugas terpisah.

## Status implementasi

- [x] `index.html` menjadi landing page statis. Kontennya tidak bergantung pada Supabase.
- [x] Aplikasi siswa dipindahkan ke `app.html`; shell lama dan empat modul tetap dimuat melalui `assets/js/index.js`.
- [x] CTA Masuk pada landing mengarah ke aplikasi siswa.
- [x] `explorer.html` mengarahkan ke `app.html`.
- [x] `old/index.html` menyimpan shell aplikasi terdahulu sebagai arsip.
- [x] `assets/css/app-theme.css` menyelaraskan shell dan sebagian komponen modul dengan palet hijau landing.
- [x] Rute utama dan aplikasi diberi `noindex, nofollow, noarchive` untuk sementara.
- [ ] Tinjau isi program, nomor WhatsApp, seluruh link, dan tampilan sebelum rilis.
- [ ] Setelah persetujuan publikasi, putuskan kapan menghapus `noindex` dan menambahkan canonical/metadata berbasis domain.

## Alur halaman

| URL/file | Peran |
|---|---|
| `/` (`index.html`) | Landing page publik Robopanda; statis dan tidak membaca CMS. |
| `/app.html` | Aplikasi siswa yang menggunakan autentikasi, data, dan modul Supabase yang sudah ada. |
| `/explorer.html` | URL lama yang dialihkan ke `/app.html`. |
| `/old/index.html` | Arsip shell aplikasi lama, bukan rute aktif. |

Modul Explorer, Galeri, Kurikulum, dan Rekap Absensi tetap bagian aplikasi siswa. Landing tidak memuat data siswa/absensi dan tidak menyalin fungsi aplikasi ke halaman pemasaran. Perubahan migrasi CMS di repo Admin belum dihubungkan ke landing; jangan membaca data `leads` dari halaman publik.

## Sebelum publikasi

### Konten dan kontak

- Landing saat ini hanya menampilkan **Level Robotic** dengan sublevel aktif yang ditemukan saat pemeriksaan baca-saja Supabase: **WeDo Basic**, **WeDo Plus**, **Coding Scratch**, dan **Roblox Studio**.
- **Yahboom** belum muncul sebagai sublevel Robotic di data Supabase yang terbaca; jangan ditampilkan sebagai program aktif sebelum datanya ditambahkan atau dikonfirmasi pemilik.
- **Godot** belum tercatat di Supabase dan hanya ditampilkan sebagai rencana pengembangan, bukan program yang sudah tersedia.
- Konfirmasi copywriting, nomor WhatsApp, dan informasi yang boleh ditampilkan ke publik. Nomor saat ini ditulis di `assets/js/landing.js`; interaksi dialog bukan mekanisme privasi, karena nomor dapat dibaca dari source.
- Tambahkan hanya harga, usia, jadwal, lokasi, testimoni, statistik, atau logo mitra yang sudah diverifikasi dan mendapat izin.
- Pastikan ada jalur kontak dan kebijakan privasi yang sesuai bila kemudian ditambahkan formulir atau pengumpulan data.

### Rilis dan indeks mesin pencari

- Saat ini root, aplikasi, dan arsip meminta mesin pencari untuk tidak mengindeksnya. `noindex` tidak membatasi akses pengunjung dan bukan pengganti autentikasi.
- Domain kustom di `CNAME` adalah `robopanda.my.id`. Cocokkan konfigurasi domain/HTTPS production sebelum menambahkan canonical, Open Graph URL, sitemap, robots, atau structured data.
- Hapus `noindex` dari landing hanya setelah konten dan deployment disetujui. Aplikasi dan arsip tetap sebaiknya `noindex`.
- Jangan hubungkan landing ke tabel CMS sampai skema, status publish, izin publik, dan RLS sudah ditinjau serta diuji.

## Pemeriksaan sebelum dianggap selesai

- Buka landing di desktop dan ponsel kecil (360–390 px); pastikan navigasi, CTA, dialog WhatsApp, FAQ, dan footer berfungsi serta tidak ada overflow horizontal.
- Ikuti CTA Masuk dari header dan footer; pastikan `/app.html` memuat SPA tanpa merusak login, navigasi role, atau modul.
- Verifikasi keempat modul tetap dapat dibuka dan tampilan tema baru terbaca pada ukuran layar desktop dan mobile.
- Periksa console untuk error, tautan lokal, redirect `explorer.html`, serta meta robots pada landing, aplikasi, dan arsip.
- Jalankan pemeriksaan sintaks JavaScript dan `git diff --check`. Repo tidak mendefinisikan test runner atau proses build.

## Batas integrasi Supabase

Aplikasi siswa tetap memakai client Supabase dan tabel yang sudah digunakan oleh modul-modulnya. Perubahan ini tidak mengganti skema, kredensial, autentikasi, policy RLS, atau loader data aplikasi. Landing tetap statis sampai integrasi CMS lintas repo disepakati dan diuji di lingkungan aman; tabel kontak/lead tidak boleh dibaca oleh publik.
