# Migrasi Database — Landing Page CMS

Folder ini berisi migrasi SQL **berurutan** untuk fitur pengelolaan konten landing page dari Admin.
Lihat rancangan lengkap di [`../website/ADMIN-KONTEN-WEBSITE.md`](../website/ADMIN-KONTEN-WEBSITE.md).

> Status: **USULAN**. Belum diterapkan ke database live. Tinjau, uji di project non-production,
> lalu terapkan berurutan setelah field & alur persetujuan disepakati.

## Daftar migrasi (urutan naik)

| Urutan | File | Isi |
|---|---|---|
| 1 | `0001_landing_cms_tables.up.sql` | Helper function + 6 tabel + index + trigger `updated_at` |
| 2 | `0002_landing_cms_rls.up.sql` | Aktifkan RLS + policy (publik baca published, super_admin kelola, leads insert-only) |

## Rollback (urutan terbalik)

| Urutan | File | Fungsi |
|---|---|---|
| 1 | `0002_landing_cms_rls.down.sql` | Drop semua policy + matikan RLS |
| 2 | `0001_landing_cms_tables.down.sql` | Drop tabel + function |

## Prasyarat

- Tabel `public.levels`, `public.user_profiles`, `auth.users` sudah ada.
- Extension `pgcrypto` (`gen_random_uuid()`) aktif — default di Supabase.

## Cara menerapkan (non-production)

1. Siapkan project Supabase **staging** — jangan jalankan di production dulu.
2. Jalankan berurutan di SQL Editor / `psql`:
   - `0001_landing_cms_tables.up.sql`
   - `0002_landing_cms_rls.up.sql`
3. (Opsional) isi data contoh minimal untuk uji baca.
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

- Nama policy memakai `snake_case` tanpa spasi agar portabel.
- Semua file idempoten (`if not exists`, `if exists`) — aman diulang, tetap uji di staging.
- Jangan menaruh service-role key di client; notifikasi lead lewat Edge Function/server-side.