# Persiapan — Bagian Admin (Pengelolaan Konten Website)

> Dokumen **persiapan/blueprint** untuk membangun bagian **Admin** yang mengelola konten
> landing page Robopanda. Ini adalah kelanjutan dari
> [`REVIEW-LANDING-PAGE.md`](REVIEW-LANDING-PAGE.md) **§8** dan menjadi acuan lintas repo:
> **website** (repo ini), **admin** (`SaepudinAep/robotic---admin`), dan **database** (Supabase).
>
> Status: **USULAN**. Tabel, field, RLS, dan alur persetujuan **belum** diterapkan ke database
> live. Migrasi apa pun harus ditinjau dan diuji pada project non-production lebih dulu.

---

## 1. Tujuan

Menyiapkan fondasi agar **konten landing page bisa dikelola dari Admin** (tanpa mengedit kode),
sekaligus menjaga keamanan data. Hasil akhir yang diinginkan:

- Tim (role berwenang) bisa mengubah **hero, program, FAQ, testimoni, mitra, dan pengaturan
  halaman** lewat form Admin.
- Perubahan mengikuti alur **draft → pratinjau → publikasi** (tidak langsung tayang).
- Landing page hanya menampilkan konten berstatus **published**, dan tetap tampil (fallback
  statis) bila Supabase gagal.
- Data **calon pendaftar (`leads`)** terpisah dari konten publik dan hanya bisa dibaca staf
  berwenang.

## 2. Ruang lingkup

**Termasuk (in scope):**

- Skema tabel CMS konten publik + `leads` beserta **RLS**-nya (usulan, lihat §4–§5).
- Spesifikasi **modul Admin** (route, tab, field form, validasi, alur publish) — §6.
- Pola **integrasi landing page** (baca published-only + fallback + kode pembaca) — §7.
- Urutan penerapan lintas repo dan checklist DoD — §8–§9.

**Tidak termasuk (out of scope dokumen ini):**

- Mengubah desain visual landing page (sudah dibahas di `REVIEW-LANDING-PAGE.md`).
- Implementasi kode modul di repo Admin (dilakukan di repo tersebut setelah field disepakati).
- Sinkronisasi data lama (migrasi isi) — dibahas terpisah setelah skema final.

## 3. Peran & hak akses

Role yang sudah ada di `user_profiles.role` (lihat `plan/database/schema.sql` dan
`assets/js/index.js`): `super_admin`, `teacher`, `pic`, `student`, `guest`.

| Aksi | `super_admin` | `pic` | `teacher` | `student`/`guest` |
|---|:---:|:---:|:---:|:---:|
| Lihat konten **published** di landing | ✅ | ✅ | ✅ | ✅ (publik) |
| Kelola konten (draft/publish) | ✅ | ⛔ | ⛔ | ⛔ |
| Lihat & olah `leads` | ✅ | ✅ (opsional) | ⛔ | ⛔ |
| Kirim `leads` (form publik) | — | — | — | ✅ (anon) |

> Rekomendasi: mulai dari **`super_admin`** sebagai satu-satunya pengelola konten. Bila nanti
> butuh peran khusus (mis. `admin_konten`), tambahkan sebagai nilai `user_role` baru **dan**
> perbarui policy RLS + filter menu Admin. Jangan mengandalkan penyembunyian menu di browser
> sebagai kontrol akses — RLS tetap wajib.

---

## 4. Model data (usulan)

Konten publik dipisah dari data pendaftar. Semua tabel memakai `is_published` + jejak publish
(`published_at`, `published_by`) agar landing page hanya membaca konten yang sudah disetujui.

| Tabel | Fungsi | Baris kunci |
|---|---|---|
| `landing_settings` | Pengaturan halaman (key-value): headline, subheadline, label/URL CTA, WA, kontak, SEO | `key` unik, `value` |
| `landing_programs` | Program/jenjang (Kiddy, Beginner, Robotic) | `name`, `age_range`, `highlights[]`, `order_index`, `is_published` |
| `landing_faqs` | Pertanyaan umum | `question`, `answer`, `order_index`, `is_published` |
| `landing_testimonials` | Testimoni orang tua/siswa | `quote`, `author_name`, `rating`, `consent_obtained`, `is_published` |
| `landing_partners` | Logo sekolah/mitra | `name`, `logo_url`, `order_index`, `is_published` |
| `leads` | Calon pendaftar (form konsultasi) | `name`, `phone`, `email`, `status`, `consent` |

### 4.1 DDL usulan (DRAFT — jangan dijalankan langsung ke production)

```sql
-- =====================================================================
-- DRAFT MIGRATION — Landing Page CMS. USULAN, bukan migrasi final.
-- Tinjau field + RLS + alur persetujuan sebelum menerapkan ke production.
-- =====================================================================

-- Helper RLS: ambil role user aktif dari user_profiles
create or replace function public.current_user_role()
returns text language sql stable security definer set search_path = public as $$
  select role::text from public.user_profiles where id = auth.uid();
$$;

-- 1) Pengaturan halaman (key-value)
create table if not exists public.landing_settings (
  id          uuid primary key default gen_random_uuid(),
  key         text not null unique,
  value       text,
  updated_at  timestamptz not null default now(),
  updated_by  uuid references auth.users(id)
);

-- 2) Program / jenjang
create table if not exists public.landing_programs (
  id           uuid primary key default gen_random_uuid(),
  level_id     uuid references public.levels(id),
  name         text not null,
  age_range    text,
  description  text,
  highlights   text[] default '{}',
  emoji        text,
  order_index  integer not null default 0,
  is_published boolean not null default false,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  updated_by   uuid references auth.users(id),
  published_at timestamptz,
  published_by uuid references auth.users(id)
);

-- 3) FAQ
create table if not exists public.landing_faqs (
  id           uuid primary key default gen_random_uuid(),
  question     text not null,
  answer       text not null,
  order_index  integer not null default 0,
  is_published boolean not null default false,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  updated_by   uuid references auth.users(id),
  published_at timestamptz,
  published_by uuid references auth.users(id)
);

-- 4) Testimoni (perhatikan privasi data anak)
create table if not exists public.landing_testimonials (
  id                uuid primary key default gen_random_uuid(),
  quote             text not null,
  author_name       text not null,
  author_role       text,
  rating            integer check (rating between 1 and 5),
  avatar_url        text,
  is_minor          boolean not null default false,
  consent_obtained  boolean not null default false,
  order_index       integer not null default 0,
  is_published      boolean not null default false,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  updated_by        uuid references auth.users(id),
  published_at      timestamptz,
  published_by      uuid references auth.users(id)
);

-- 5) Mitra / logo sekolah
create table if not exists public.landing_partners (
  id           uuid primary key default gen_random_uuid(),
  name         text not null,
  logo_url     text,
  website_url  text,
  order_index  integer not null default 0,
  is_published boolean not null default false,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

-- 6) Leads (calon pendaftar) — terpisah dari konten publik
create table if not exists public.leads (
  id          uuid primary key default gen_random_uuid(),
  name        text not null,
  phone       text,
  email       text,
  message     text,
  source      text default 'landing',
  status      text not null default 'baru'
              check (status in ('baru','dihubungi','selesai','batal')),
  consent     boolean not null default false,
  user_agent  text,
  created_at  timestamptz not null default now(),
  handled_by  uuid references auth.users(id),
  handled_at  timestamptz
);

create index if not exists idx_landing_programs_pub on public.landing_programs (is_published, order_index);
create index if not exists idx_landing_faqs_pub     on public.landing_faqs (is_published, order_index);
create index if not exists idx_leads_status          on public.leads (status, created_at desc);
```

> Catatan: `level_id` menghubungkan program ke tabel `levels` yang sudah ada agar konsisten
> dengan data kurikulum. `highlights` memakai `text[]` (bisa juga `jsonb` bila butuh struktur).

---

## 5. RLS & keamanan

Prinsip: **publik hanya baca yang published**, **tulis hanya role berwenang**, **`leads`
hanya insert publik (tanpa baca)**.

### 5.1 Policies (DRAFT)

```sql
-- Aktifkan RLS di semua tabel
alter table public.landing_settings     enable row level security;
alter table public.landing_programs     enable row level security;
alter table public.landing_faqs         enable row level security;
alter table public.landing_testimonials enable row level security;
alter table public.landing_partners     enable row level security;
alter table public.leads                enable row level security;

-- --- Baca publik: hanya baris yang sudah dipublikasikan ---
create policy "program baca published"    on public.landing_programs
  for select using (is_published = true);
create policy "faq baca published"        on public.landing_faqs
  for select using (is_published = true);
create policy "testimoni baca published"  on public.landing_testimonials
  for select using (is_published = true and consent_obtained = true);
create policy "mitra baca published"      on public.landing_partners
  for select using (is_published = true);
create policy "pengaturan baca publik"    on public.landing_settings
  for select using (true);  -- hanya berisi konfigurasi publik (hero, WA, SEO)

-- --- Kelola penuh: super_admin (semua baris, termasuk draft) ---
create policy "program kelola admin"    on public.landing_programs
  for all using (public.current_user_role() = 'super_admin')
  with check (public.current_user_role() = 'super_admin');
create policy "faq kelola admin"        on public.landing_faqs
  for all using (public.current_user_role() = 'super_admin')
  with check (public.current_user_role() = 'super_admin');
create policy "testimoni kelola admin"  on public.landing_testimonials
  for all using (public.current_user_role() = 'super_admin')
  with check (public.current_user_role() = 'super_admin');
create policy "mitra kelola admin"      on public.landing_partners
  for all using (public.current_user_role() = 'super_admin')
  with check (public.current_user_role() = 'super_admin');
create policy "pengaturan kelola admin" on public.landing_settings
  for all using (public.current_user_role() = 'super_admin')
  with check (public.current_user_role() = 'super_admin');

-- --- Leads: publik hanya boleh INSERT (form), wajib consent ---
create policy "publik kirim lead" on public.leads
  for insert with check (consent = true);
create policy "staf baca lead" on public.leads
  for select using (public.current_user_role() in ('super_admin','pic'));
create policy "staf update lead" on public.leads
  for update using (public.current_user_role() in ('super_admin','pic'))
  with check (public.current_user_role() in ('super_admin','pic'));
-- Tidak ada policy DELETE untuk anon; hapus/arsip hanya super_admin (tambahkan bila perlu).
```

### 5.2 Matriks akses ringkas

| Tabel | Anon / Guest | Student / Teacher | Pic | Super Admin |
|---|---|---|---|---|
| `landing_*` (konten) | SELECT published | SELECT published | SELECT published | **ALL** |
| `landing_settings` | SELECT | SELECT | SELECT | **ALL** |
| `leads` | INSERT (consent) | ⛔ | SELECT/UPDATE | SELECT/UPDATE (+DELETE) |

### 5.3 Catatan keamanan penting

1. **Jangan taruh `api_secret`/service-role key di browser.** Publishable key boleh; secret
   tidak. Pengiriman notifikasi lead (email/WA) harus lewat **Edge Function / server-side**.
2. **Proteksi spam** `leads`: RLS tidak bisa rate-limit. Tambahkan **CAPTCHA** (mis. hCaptcha)
   dan/atau Edge Function dengan rate-limit per IP sebelum `insert`.
3. **Persetujuan privasi**: form `leads` wajib punya checkbox consent; testimoni yang memuat
   foto/nama anak hanya tayang bila `consent_obtained = true` (sudah dipaksa di policy).
4. **Uji dengan role nyata** (anon, student, teacher, pic, super_admin). Filter menu di browser
   **bukan** kontrol akses — RLS-lah yang menentukan.
5. **`current_user_role()` SECURITY DEFINER** harus `search_path` tetap (sudah diset) agar aman.


