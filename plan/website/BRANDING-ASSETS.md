# Branding & Aset (Logo, Favicon, OG Image)

> Status: **draft** — migrasi `migrations/2026-12-20-site-branding.sql` belum dijalankan ke database live.
> Melibatkan dua repo: **admin** (`SaepudinAep/robotic---admin`) dan **website** (repo ini).

## 1. Arsitektur

```
[Admin] modules/branding-settings.js
   │  pilih file + validasi (tipe/ukuran/dimensi)
   ├─ Edge Function `cloudinary-sign` (action: get_signature, folder: branding/...)
   ├─ POST ke Cloudinary (signed upload) → secure_url
   └─ upsert public.site_branding (id = true)
                     │
[Website] assets/js/branding.js (auto-run)
   ├─ select site_branding (publik, cache 2 menit)
   ├─ favicon + apple-touch-icon + meta og:image/twitter:image
   └─ logo header/footer/login + watermark modal
        └─ gagal/tabel belum ada → tetap pakai aset statis di HTML
```

## 2. Aset yang dikelola

| Aset | Kolom `site_branding` | Rekomendasi | Batas upload |
|---|---|---|---|
| Logo utama | `logo_url` | PNG/SVG/WebP, min 200×64 | 2 MB |
| Logo alternatif | `logo_dark_url` | PNG/SVG/WebP, min 200×64 | 2 MB |
| Favicon | `favicon_url` | PNG/SVG 32×32 atau 64×64 | 512 KB |
| Apple touch icon | `apple_touch_icon_url` | PNG 180×180 | 1 MB |
| OG image | `og_image_url` | JPG/PNG 1200×630 | 2 MB |
| Watermark galeri | `watermark_url` | PNG transparan, lebar min 200 | 1 MB |
| Alt logo | `logo_alt` | Teks singkat (maks 120) | — |

Semua kolom **nullable**; kosong = website memakai fallback statis. Tidak ada `NOT NULL` agar
pengosongan aset tidak memblokir penyimpanan.

## 3. Database (draft migrasi)

File: `migrations/2026-12-20-site-branding.sql` (repo admin).

- Tabel `public.site_branding` single-row (`id boolean primary key default true check (id)`).
- Preflight menghentikan migrasi bila `site_branding` sudah ada (struktur tidak divalidasi ulang oleh
  `CREATE TABLE IF NOT EXISTS`) dan memastikan `user_profiles`, `app_menus`, `menu_categories` tersedia.
- `app_menus.allowed_level_ids` bertipe **`uuid[]`** → gunakan `array[]::uuid[]` (bukan `text[]`).
- Kolom audit: `updated_at` (trigger), `updated_by` (FK `auth.users`).
- RLS:
  - `select` untuk `anon, authenticated` (website butuh baca publik).
  - `insert/update/delete` hanya `super_admin` via fungsi `public.branding_is_super_admin()` (`SECURITY DEFINER`, `search_path = ''`).
- Grants per kolom: `anon` hanya kolom aset publik; `authenticated` termasuk `updated_at`/`updated_by`
  (dibutuhkan form admin); `service_role` penuh. Fungsi `branding_is_super_admin()` di-revoke dari
  `public`, `anon`, dan `service_role`, lalu hanya `authenticated` yang boleh `EXECUTE`.
- Registrasi menu: kategori `Pengaturan` (`category_key = 'pengaturan'`, `admin_v2`) +
  `app_menus` route `branding-settings` (`allowed_roles = ['super_admin']`, ikon `fa-solid fa-image`).

**Sebelum menerapkan:** jalankan preflight (tabel `user_profiles` ada), uji di staging, lalu cek:

```sql
select * from public.site_branding;
select title, route, allowed_roles
from public.app_menus
where route = 'branding-settings';
```

## 4. Modul admin

File: `modules/branding-settings.js` (repo admin).

- Guard: `init(canvas, profile)` menolak selain `super_admin`.
- Enam kartu aset: preview, input URL manual, tombol **Upload**, **Salin**, **Hapus**.
- Upload memakai akun Cloudinary aktif (`cloudinary_accounts.is_active = true`) melalui Edge Function
  `cloudinary-sign` dengan folder `branding/<jenis>`; **tidak ada API secret di browser**.
- Validasi klien: tipe gambar, ukuran per aset, dimensi minimum (SVG tanpa dimensi tetap diizinkan).
- Tombol **Simpan Perubahan** baru aktif bila ada perubahan; upsert `id = true` + `updated_by`.
- Bila tabel belum ada: UI menampilkan pesan migrasi dan menonaktifkan simpan (tidak error diam).
- Status di header: waktu simpan terakhir + akun Cloudinary yang dipakai.

## 5. Loader website

File: `assets/js/branding.js` (repo ini), dimuat oleh `index.html` dan `assets/js/index.js`.

- Query `site_branding` (kolom eksplisit, `id = true`), cache `sessionStorage` **2 menit**.
- Menerapkan: `link[rel=icon]`, `link[rel=apple-touch-icon]` (sekaligus `type` sesuai ekstensi),
  `meta[property="og:image"]`, `meta[name="twitter:image"]`, `img.main-logo`,
  `.login-box-logo img`, `header .brand img`, `footer .footer-brand img`, `.modal-watermark`.
- Merge dengan `FALLBACK` statis; query gagal/tabel belum ada → tidak mengubah apa pun.
- Versi cache aplikasi dinaikkan ke **9.0** (`app.html` + `APP_VERSION`).

**Catatan SEO:** `og:image` yang diubah lewat JavaScript **tidak** dibaca crawler sosial yang tidak
menjalankan JS. Tag statis di `index.html` tetap menjadi fallback utama; untuk OG dinamis perfull,
perlu rendering server-side/Edge (di luar scope).

## 6. Keamanan

- Hanya `super_admin` yang boleh menulis (RLS + guard UI).
- Bucket/URL publik: aset branding memang tampil publik. **Jangan** unggah dokumen sensitif.
- SVG berpotensi memuat konten aktif bila dibuka langsung; gunakan PNG bila tidak perlu SVG.
- Batas ukuran membantu mencegah kuota habis; pantau `cloudinary_accounts.current_usage_gb`.
- Jangan menaruh API secret/service-role key di client.

## 7. Uji yang sudah dijalankan

| Uji | Hasil |
|---|---|
| `node --check` modul admin & loader website | PASS |
| Unit harness admin (6 aset, normalisasi, tipe/ukuran, URL) | 11/11 PASS |
| Unit harness website (favicon/type, apple, OG, logo, watermark, fallback) | 12/12 PASS |
| Migrasi SQL dijalankan | **Belum** (staging menyusul) |

Uji manual yang disarankan setelah migrasi: upload tiap aset sebagai `super_admin`, refresh website
(cache 2 menit), cek favicon di tab, cek logo di login/header/footer, cek buka PDF/OG di WhatsApp,
dan pastikan `teacher/pic` tidak bisa membuka route `branding-settings` langsung.
