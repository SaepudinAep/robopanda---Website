# Migrasi Database — Landing Page CMS

Folder ini berisi migrasi SQL **berurutan** untuk fitur pengelolaan konten landing page dari Admin.
Lihat rancangan lengkap di [`../website/ADMIN-KONTEN-WEBSITE.md`](../website/ADMIN-KONTEN-WEBSITE.md).

> Status: **USULAN**. Belum diterapkan ke database live. Tinjau, uji di project non-production,
> lalu terapkan berurutan setelah field & alur persetujuan disepakati.

## Daftar file

| Urutan | File | Isi |
|---|---|---|
| 0 | `0000_preflight_check.sql` | **Read-only** — cek tabel/fungsi/dependency sebelum migrasi |
| 1 | `0001_landing_cms_tables.up.sql` | Function ber-namespace + 6 tabel + index + trigger + **RLS ON** |
| 2 | `0002_landing_cms_rls.up.sql` | Policy: publik baca published, super_admin kelola, leads insert-only |

Rollback (urutan **terbalik**):

| Urutan | File | Fungsi |
|---|---|---|
| 1 | `0002_landing_cms_rls.down.sql` | Drop semua policy + matikan RLS |
| 2 | `0001_landing_cms_tables.down.sql` | Drop tabel + function |

## Keputusan desain (hasil review)

- **Fungsi ber-namespace** `landing_current_user_role()` & `landing_set_updated_at()` — menghindari
  `CREATE OR REPLACE` menimpa fungsi bernama generik milik modul lain.
- **RLS diaktifkan di 0001** (defense-in-depth) — tabel tidak terbuka walau 0002 belum jalan.
  **Jalankan 0001 + 0002 berurutan tanpa jeda; jangan isi data sebelum 0002.**
- **`CREATE TABLE IF NOT EXISTS`** tidak memperbaiki tabel yang sudah ada dengan kolom berbeda —
  jalankan `0000_preflight_check.sql` dulu; jika ada baris, rekonsiliasi manual.

## Prasyarat

- Tabel `public.levels`, `public.user_profiles`, `auth.users` sudah ada.
- Extension `pgcrypto` (`gen_random_uuid()`) aktif — default di Supabase.

## Cara menerapkan (non-production)

1. Siapkan project Supabase **staging** — jangan jalankan di production dulu.
2. Jalankan **`0000_preflight_check.sql`** (read-only). Pastikan:
   - Tabel CMS **belum ada** (hasil kosong).
   - Dependency `levels` & `user_profiles` **ada** (2 baris).
3. Jalankan berurutan:
   - `0001_landing_cms_tables.up.sql`
   - `0002_landing_cms_rls.up.sql`  (langsung setelah 0001)
4. Uji RLS dengan role nyata: anon, student, teacher, pic, super_admin.

## Cara rollback

1. `0002_landing_cms_rls.down.sql`
2. `0001_landing_cms_tables.down.sql`

## Uji yang wajib lolos

- Anon hanya bisa `select` baris `is_published = true` (program/faq/testimoni/mitra).
- Anon **tidak** bisa `select` `leads`; hanya `insert` dengan `consent = true`.
- `super_admin` bisa CRUD semua (termasuk draft).
- `pic` bisa baca/ubah `leads`, tidak kelola konten.
- Trigger `updated_at` memperbarui kolom saat `update`.

## Catatan

- Nama policy `snake_case` tanpa spasi agar portabel.
- Semua file idempoten (`if not exists`, `if exists`) — aman diulang, tetap uji di staging.
- Jangan menaruh service-role key di client; notifikasi lead lewat Edge Function/server-side.