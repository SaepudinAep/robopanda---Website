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

### 2.1 Kepatuhan terhadap Rencana Aksi (Tahap 4)

Dokumen ini adalah deliverable **Tahap 4 — "Tugas Admin terpisah"** dari
[`RENCANA-AKSI-LANDING-PAGE.md`](RENCANA-AKSI-LANDING-PAGE.md). Pemetaan tanggung jawab:

| Poin Rencana Aksi (Tahap 4) | Dipenuhi di |
|---|---|
| 1. Menilai modul & skema yang ada sebelum menambah struktur | §4 — dipetakan ke `levels`, `gallery_contents`, `menu_categories`, `app_menus` yang **sudah ada** |
| 2. CMS minimum (validasi, urutan, draft/published, pratinjau) | §4 (field) + §6 (form & workflow) |
| 3. Pisahkan konten publik dari `leads`; landing tak baca lead/draft | §4, §5, §7 |
| 4. RLS/grants akses publik & role Admin | §5 |
| 5. Tidak kirim API secret/service-role ke browser | §5.3 |
| 6. Migrasi dapat ditinjau + cara uji/rollback | §4, §8 |
| 7. Tidak mengubah repo Website (kecuali diminta integrasi) | Dokumen ini **hanya usulan**; kode modul dikerjakan di **repo Admin** |

> **Batas kerja:** persiapan ini tidak mengubah modul aplikasi Website. Landing statis kini berada di
> `index.html`, aplikasi siswa di `app.html`; landing belum membaca CMS. Integrasi lintas-repo
> baru dilakukan di **Tahap 5** setelah field & RLS disepakati.

---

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
| `landing_hero_slides` | Foto hero slideshow landing page | `image_url` (Cloudinary), `alt_text`, `caption`, `order_index`, `crop_x`, `crop_y`, `crop_zoom`, `consent_obtained`, `is_published` |
| `leads` | Calon pendaftar (form konsultasi) | `name`, `phone`, `email`, `status`, `consent` |

Slideshow hero berganti otomatis setiap 6 detik, berhenti saat pointer/fokus berada di area carousel,
menyediakan kontrol jeda/navigasi manual, dan tidak otomatis berjalan bila `prefers-reduced-motion` aktif.
Disarankan mengelola 2–3 foto landscape. Jika tidak ada foto terbit atau tabel belum tersedia, ilustrasi
hero statis tetap menjadi fallback.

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
alter table public.landing_hero_slides  enable row level security;
alter table public.leads                enable row level security;

-- --- Baca publik: hanya baris yang sudah dipublikasikan ---
create policy "program baca published"    on public.landing_programs
  for select using (is_published = true);
create policy "faq baca published"        on public.landing_faqs
  for select using (is_published = true);
create policy "testimoni baca published"  on public.landing_testimonials
  for select using (is_published = true and consent_obtained = true);
create policy "hero baca published"       on public.landing_hero_slides
  for select using (is_published = true);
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


---

## 6. Struktur modul Admin (spesifikasi)

### 6.1 Registrasi menu

Daftarkan modul lewat mekanisme menu yang sudah ada (bukan `menu-manager` yang mengatur
navigasi). Contoh baris data:

- `menu_categories`: `title = 'Konten Website'`, `category_key = 'konten-website'`,
  `target_app = 'admin'`, `is_active = true`.
- `app_menus`: `title = 'Konten Website'`, `route = 'konten-website'`,
  `icon_class = 'fa-solid fa-globe'`, `category = <id kategori di atas>`,
  `allowed_roles = {super_admin}`, `order_index`, `is_active = true`.

### 6.2 Tab & field form

| Tab | Aksi | Field utama | Validasi |
|---|---|---|---|
| **Pengaturan Halaman** | Edit (key-value) | `hero_headline`, `hero_subheadline`, `cta_primary_label`, `cta_primary_url`, `whatsapp_number`, `contact_email`, `seo_title`, `seo_description`, `og_image_url` | wajib: headline, WA; URL valid; panjang ≤ batas |
| **Program** | List + Form | `name`, `age_range`, `description`, `highlights[]`, `emoji`, `level_id`, `order_index`, `is_published` | `name` unik per level; urutan angka |
| **FAQ** | List + Form | `question`, `answer`, `order_index`, `is_published` | wajib q&amp;a |
| **Testimoni** | List + Form | `quote`, `author_name`, `author_role`, `rating (1–5)`, `avatar_url`, `is_minor`, `consent_obtained`, `order_index`, `is_published` | publish butuh `consent_obtained` |
| **Mitra** | List + Form | `name`, `logo_url`, `website_url`, `order_index`, `is_published` | URL valid |
| **Slideshow Hero** | List + Form | Upload foto, `alt_text`, `caption`, `order_index`, `consent_obtained`, `is_published` | foto landscape; URL Cloudinary; alt text wajib; izin wajib sebelum publish |
| **Leads** | Tabel + Detail | `name`, `phone`, `email`, `message`, `status`, `created_at` | read-only isi; ubah `status` |

### 6.3 Alur publish (workflow)

```
[Isi/Edit form] → Simpan DRAFT (is_published = false)
      → Pratinjau (render landing dengan data draft)
      → Publikasikan (is_published = true; published_at/by diisi)
      → Tampil di landing (publik)
      ↺ Unpublish kapan saja (kembali ke draft)
```

### 6.4 Aturan implementasi

- **Pratinjau sebelum publikasi** wajib ada (render komponen landing dengan data draft).
- **Validasi di server & klien** (RLS + `check` constraint + validasi form).
- **Audit**: isi `updated_by`/`updated_at` setiap simpan; `published_by`/`published_at` saat
  publish. Bila perlu jejak lengkap, tulis ke `activity_logs` (tabel sudah ada).
- **Soft delete** bila ragu (tambah `is_deleted boolean`), jangan hard-delete konten yang tayang.
- Batasi akses form ke `super_admin` (RLS + guard UI).

---

## 7. Integrasi landing page (baca published-only + fallback)

Landing page **tidak** mengimpor draft. Pola yang disarankan: satu modul pembaca bersama
`assets/js/cms.js` yang mengembalikan **fallback statis** bila Supabase gagal atau data kosong.

### 7.1 Kode pembaca (usulan, siap pakai)

```js
// assets/js/cms.js — pembaca konten landing (published-only + fallback)
import { supabase } from './config.js';

// Fallback statis (tetap tampil walau DB gagal) — isi sesuai brand.
export const FALLBACK = {
  settings: {
    hero_headline: 'Tempat Anak Belajar Merakit Robot & Berpikir Kreatif',
    hero_subheadline: 'Kelas robotik interaktif untuk usia 5–15 tahun.',
    cta_primary_label: 'Coba Kelas Gratis',
    cta_primary_url: 'https://wa.me/6281234567890',
    whatsapp_number: '6281234567890',
    contact_email: 'halo@robopanda.id',
  },
  programs: [], faqs: [], testimonials: [], partners: [],
};

async function safeSelect(table, query) {
  try {
    const { data, error } = await query;
    if (error) throw error;
    return data ?? [];
  } catch (e) {
    console.warn(`[cms] gagal memuat ${table}:`, e?.message || e);
    return null; // null = sinyal fallback
  }
}

export async function getSettings() {
  const rows = await safeSelect('landing_settings',
    supabase.from('landing_settings').select('key,value'));
  if (!rows) return FALLBACK.settings;
  return { ...FALLBACK.settings, ...Object.fromEntries(rows.map(r => [r.key, r.value])) };
}

export async function getPrograms() {
  const rows = await safeSelect('landing_programs',
    supabase.from('landing_programs').select('*').eq('is_published', true).order('order_index'));
  return rows ?? FALLBACK.programs;
}

export async function getFaqs() {
  const rows = await safeSelect('landing_faqs',
    supabase.from('landing_faqs').select('*').eq('is_published', true).order('order_index'));
  return rows ?? FALLBACK.faqs;
}

export async function getTestimonials() {
  const rows = await safeSelect('landing_testimonials',
    supabase.from('landing_testimonials').select('*')
      .eq('is_published', true).eq('consent_obtained', true).order('order_index'));
  return rows ?? FALLBACK.testimonials;
}

export async function getPartners() {
  const rows = await safeSelect('landing_partners',
    supabase.from('landing_partners').select('*').eq('is_published', true).order('order_index'));
  return rows ?? FALLBACK.partners;
}

// Kirim lead (form konsultasi) — hanya insert, wajib consent.
export async function submitLead(payload) {
  const { error } = await supabase.from('leads').insert({
    name: payload.name,
    phone: payload.phone,
    email: payload.email,
    message: payload.message,
    source: 'landing',
    consent: true,
  });
  if (error) throw error;
  return true;
}
```

### 7.2 Prinsip integrasi

- **Published-only**: semua query memakai `.eq('is_published', true)` (testimoni + `consent_obtained`).
- **Fallback**: bila `error`/kosong → pakai `FALLBACK`; landing tetap tampil & SEO tidak kosong.
- **Jangan render `innerHTML` tanpa escape**: pakai `escapeHtml` (`assets/js/utils.js`) untuk
  teks dari DB.
- **Status error jelas**: tampilkan pesan halus (bukan halaman kosong) bila data gagal dimuat.
- **Lazy-load gambar** galeri/mitra (`loading="lazy"`) + optimasi Cloudinary (`f_auto,q_auto`).


---

## 8. Urutan implementasi lintas repo

1. **Sepakati field & pemilik konten** (lihat §10) — selesai sebelum menulis migrasi.
2. **Database**: buat migrasi SQL berurutan (bukan menjalankan `schema.sql`) untuk §4 + §5 di
   project **non-production**; uji RLS dengan tiap role.
3. **Repo Admin** (`SaepudinAep/robotic---admin`): buat modul `konten-website` (form + list +
   pratinjau + publish) mengacu §6; daftarkan menunya.
4. **Repo Website** (ini): tambahkan `assets/js/cms.js` (§7) + sambungkan ke halaman landing;
   pastikan fallback berfungsi.
5. **Form konsultasi → `leads`** + proteksi spam (CAPTCHA/Edge Function) + notifikasi server-side.
6. **Uji menyeluruh**: alur draft→publish, hak akses tiap role, kirim lead anonim, tampilan saat
   DB mati (fallback), dan performa (Lighthouse).

## 9. Checklist Definition of Done

- [ ] Field & alur persetujuan konten disepakati.
- [ ] Migrasi §4 dibuat berurutan dan diuji di non-production.
- [ ] RLS §5 aktif; tiap role diuji (anon, student, teacher, pic, super_admin).
- [ ] Modul Admin `konten-website` terdaftar di menu & bisa CRUD tiap tab.
- [ ] Pratinjau sebelum publish berfungsi; status draft/published jelas.
- [ ] Landing page membaca **published-only** + fallback statis (tidak blank saat DB gagal).
- [ ] Testimoni anak hanya tayang bila `consent_obtained = true`.
- [ ] `leads` bisa dikirim publik (dengan consent) & hanya dibaca staf; spam protection aktif.
- [ ] Teks dari DB di-`escapeHtml`; gambar `loading="lazy"` + `f_auto,q_auto`.
- [ ] Ada jejak audit (`updated_by`, `published_by`, opsional `activity_logs`).
- [ ] Dokumentasi (`plan/README.md`) diperbarui saat skema/field berubah.

## 10. Pertanyaan terbuka (perlu keputusan)

1. **Pemilik konten & persetujuan**: siapa yang berhak publish — hanya `super_admin`, atau perlu
   peran `admin_konten` + alur review dua tahap (editor → approver)?
2. **Field final** tiap tab: apakah `landing_settings` cukup key-value, atau perlu form terstruktur
   per bagian (hero, program, CTA, SEO) dengan validasi khusus?
3. **Testimoni & data anak**: kebijakan izin foto/nama (butuh bukti consent? bentuk persetujuan
   tertulis?) dan apakah nama ditampilkan sebagian (mis. "Ibu R***").
4. **`leads`**: status yang dipakai (`baru/dihubungi/selesai/batal` cukup?), SLA follow-up, dan
   kanal notifikasi (email/WhatsApp) — lewat layanan server-side mana?
5. **Multi-sekolah**: apakah konten landing perlu dibedakan per sekolah/cabang, atau satu konten
   global? (memengaruhi skema `school_id`).
6. **Kurasi foto hero (diputuskan)**: super admin dapat memilih foto dari Galeri Sekolah,
   Galeri Private, cover materi Robotic, atau cover `materi_private`. Sumber Sekolah dan Private
   ditampilkan terpisah. Pilihan disimpan sebagai draft di `landing_hero_slides`; persetujuan
   penggunaan website harus dikonfirmasi sebelum slide diterbitkan, terutama untuk foto siswa.
   Admin dapat mengatur posisi fokus dan zoom per slide tanpa mengubah file sumber. Landing page
   tidak membaca seluruh galeri kelas secara langsung.

---

*Dokumen persiapan. Semua DDL & policy di atas adalah **USULAN** dan belum diterapkan ke database
live. Jangan menjalankan migrasi ke production sebelum field, RLS, dan alur persetujuan disepakati.
Lihat juga: [`REVIEW-LANDING-PAGE.md`](REVIEW-LANDING-PAGE.md) §8, [`../database/schema.sql`](../database/schema.sql).*


