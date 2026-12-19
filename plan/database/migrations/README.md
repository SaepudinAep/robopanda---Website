# Migrasi Database — Landing Page CMS

Dokumen ini menetapkan satu file CMS untuk ditinjau dan diuji di Supabase. Lihat rancangan fitur
di [`../website/ADMIN-KONTEN-WEBSITE.md`](../website/ADMIN-KONTEN-WEBSITE.md).

## File yang digunakan

Untuk pemasangan awal yang belum memiliki tabel CMS, gunakan
[`landing-cms-all-in-one.sql`](./landing-cms-all-in-one.sql). File ini membuat tabel, helper, trigger,
grants, dan RLS CMS dalam satu transaksi. Jalankan satu kali pada database yang belum memiliki objek CMS.

Untuk instalasi CMS yang sudah ada, [`0003_landing_hero_slides.up.sql`](./0003_landing_hero_slides.up.sql)
menambahkan tabel foto slideshow hero. Jalankan migrasi ini satu kali setelah meninjau dan mengujinya
di staging. Jangan jalankan ulang file all-in-one pada project yang sudah memiliki CMS.

Untuk tabel `landing_hero_slides` yang sudah ada, [`0004_landing_hero_crop_settings.up.sql`](./0004_landing_hero_crop_settings.up.sql)
menambahkan posisi fokus dan zoom per foto tanpa constraint validasi. Nilai lama otomatis memakai
fokus tengah dan zoom 100%. Jalankan migrasi ini sebelum memasang versi Admin dan website yang mendukung crop.

File `0001_landing_cms_tables.up.sql`, `0002_landing_cms_rls.up.sql`, serta pasangan `.down.sql`
adalah rancangan migrasi terpisah yang lebih lama. **Jangan jalankan bersamaan atau setelah file
all-in-one.** File all-in-one sengaja berhenti jika menemukan tabel/helper CMS yang sudah ada.

## Pemasangan awal CMS

1. Uji dahulu pada project Supabase staging/non-production dan ambil backup.
2. Jalankan [`0000_preflight_check.sql`](./0000_preflight_check.sql) sebagai pemeriksaan read-only.
   Tabel CMS dan helper lama harus belum ada; `public.levels` dan `public.user_profiles` harus tersedia.
3. Jika tabel `public.leads` sudah dipakai fitur lain, atau ada objek/fungsi CMS terdahulu, jangan
   lanjutkan. Rekonsiliasi skema terlebih dahulu—jangan menghapus atau menimpa objek tersebut.
4. Jalankan `landing-cms-all-in-one.sql` sekali di Supabase SQL Editor. Jika preflight di dalam file
   gagal, transaksi dibatalkan; jangan menghapus pemeriksaan agar script bisa dipaksa jalan.

## Menambahkan slideshow ke CMS yang sudah ada

1. Uji [`0003_landing_hero_slides.up.sql`](./0003_landing_hero_slides.up.sql) di project staging dan
   ambil backup. File ini khusus untuk instalasi CMS yang helper RLS-nya sudah ada.
2. Pastikan tabel `public.landing_hero_slides` belum ada dan fungsi
   `landing_cms_private.landing_current_user_role()` serta
   `landing_cms_private.landing_set_updated_at()` tersedia. Preflight di dalam file akan berhenti
   jika syarat tersebut tidak terpenuhi.
3. Jangan jalankan `0000_preflight_check.sql` atau file all-in-one untuk tahap ini; keduanya ditujukan
   untuk pemasangan awal ketika objek CMS belum dibuat.
4. Setelah fungsi Admin dan situs dipasang, jalankan migrasi di SQL Editor hanya setelah project
   target dipastikan benar. **Migrasi ini belum saya jalankan ke Production.**

## Menambahkan pengaturan crop ke slideshow yang sudah ada

1. Pastikan tabel `public.landing_hero_slides` sudah tersedia.
2. Tinjau dan uji [`0004_landing_hero_crop_settings.up.sql`](./0004_landing_hero_crop_settings.up.sql)
   di staging. Migrasi ini menambahkan `crop_x`, `crop_y`, dan `crop_zoom`, beserta grant baca publik
   untuk metadata framing; migrasi tidak mengubah URL foto atau nilai consent.
3. Jalankan migrasi di project target sebelum memasang versi Admin dan website yang membaca kolom crop.
   **Migrasi ini belum saya jalankan ke Production.**

Script ini tidak mengubah grants, policy, atau trigger pada `user_profiles`; role CMS dibaca dari
profil aktif (`role` dan `is_active`). Jadi akses pengelolaan pengguna Admin yang sudah ada tidak
diubah oleh migrasi CMS ini.

Schema `landing_cms_private` berisi helper `SECURITY DEFINER`. Jangan tambahkan schema ini ke daftar
**Exposed schemas** Supabase Data API; repository ini tidak memiliki konfigurasi Supabase lokal untuk
memverifikasi pengaturan proyek tersebut. Helper dipanggil dari policy, bukan untuk endpoint RPC.

## Validasi staging

- Anon hanya membaca setting `is_public = true`, konten yang sudah dipublikasikan, serta testimoni
  yang memiliki persetujuan.
- Persetujuan testimoni tidak diberikan sebagai kolom SELECT ke anon; database melindunginya dengan
  RLS dan menolak publikasi testimoni tanpa consent.
- Anon tidak dapat membaca leads; pengiriman lead harus menyertakan `consent = true`. Nilai sumber
  dan status awal dipaksakan server menjadi `landing` dan `baru`.
- `super_admin` dapat mengelola konten termasuk draft; `pic` dapat membaca dan mengubah status lead,
  tetapi tidak mengelola konten. Role lain tidak dapat mengubah konten atau membaca leads.
- Trigger memperbarui `updated_at` saat konten diubah.
- Tabel `landing_hero_slides` hanya menampilkan foto terbit dengan izin publikasi kepada publik;
  database menolak publikasi tanpa `consent_obtained = true`. Kolom consent tidak diberikan kepada
  anon. Hanya `super_admin` yang dapat mengelola foto, teks alternatif, caption, crop, consent, dan urutannya.
  Posisi fokus dan zoom disimpan per slide; Upload foto Admin menggunakan signed upload Cloudinary;
  database hanya menyimpan URL Cloudinary dan metadata crop.
- Jika landing nanti melakukan join/baca langsung ke `public.levels`, pastikan grant dan policy RLS
  tabel itu mengizinkan data yang memang perlu ditampilkan. Migrasi ini tidak mengubah akses `levels`.
- Insert leads dari `anon` belum memiliki rate limit/CAPTCHA. Sebelum produksi, pertimbangkan
  memindahkan pengiriman ke Edge Function dengan proteksi anti-spam dan mencabut insert langsung anon.
- Jangan menaruh service-role key di browser. Notifikasi leads harus diproses lewat server/Edge Function.

File SQL ini hanya menyiapkan lapisan database; tidak memasukkan data konten dan tidak dengan
sendirinya menambahkan panel CMS ke Admin. Perubahan kode harus dipasang bersamaan dengan migrasi
database agar menu Slideshow Hero berfungsi.

## Pembatalan

Transaksi otomatis membatalkan seluruh perubahan jika eksekusi gagal. Rollback
[`0003_landing_hero_slides.down.sql`](./0003_landing_hero_slides.down.sql) menghapus permanen data
slide; ekspor dahulu dan jalankan hanya setelah memastikan tidak ada data yang perlu dipertahankan.
[`0004_landing_hero_crop_settings.down.sql`](./0004_landing_hero_crop_settings.down.sql) hanya boleh
dijalankan bila pengaturan crop yang tersimpan memang boleh dihapus. Cloudinary assets harus dikelola terpisah.