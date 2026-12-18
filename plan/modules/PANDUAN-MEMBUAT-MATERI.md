# Panduan Membuat Materi (Bank Materi + RPP)

> Objek studi: `modules/kurikulum-module.js` (v2.4, READ-ONLY), `modules/explorer-module.js`,
> snapshot `plan/database/schema.sql`, dan [LAPORAN-DATABASE-SUPABASE.md](../database/LAPORAN-DATABASE-SUPABASE.md).
> Status: **belum ada form pembuatan materi di repo ini**; data ditulis lewat admin/SQL.
> Tipe kolom RPP di bawah **inferensi** dari kode (snapshot skema tidak memuatnya) — verifikasi di project live.

---

## 1. Ringkasan cara kerja

| Fakta | Konsekuensi saat membuat materi |
|---|---|
| Ada **dua bank materi**: `materi` (Sekolah) dan `materi_private` (Private). | Materi sekolah dan privat **tidak berbagi baris**; harus dibuat dua kali bila dipakai di dua program. |
| Nama kolom berbeda: `title`/`description` vs `judul`/`deskripsi`. | Modul menormalkan (`row.title \|\| row.judul`, `row.description \|\| row.deskripsi`), jadi isi kolom sesuai tabelnya. |
| `level_id` dipakai untuk scoping role & filter level. | **Wajib diisi**; materi tanpa `level_id` hilang dari scoping role non-admin (query/filter memakai `level_id`), meski `super_admin` masih bisa melihatnya lewat kit. |
| `sub_level_id` = kit (`sub_levels`). Null → grup pseudo "Belum Dikategorikan". | Isi `sub_level_id` agar masuk kit yang benar. |
| Riwayat/On Progress hanya menampilkan materi yang punya baris `pertemuan_kelas` / `pertemuan_private`. | Materi baru tidak muncul di On Progress sebelum dicatat pertemuannya. |
| Modul tidak melakukan `insert/update/delete`. | Pembuatan materi = SQL/admin; jangan berharap UI di situs siswa. |

---

## 2. Kolom yang benar-benar dibaca modul

### 2.1 `materi` (program Sekolah)
`id, title, description, detail, level_id, sub_level_id, order_index, created_at, image_url,
alokasi_waktu, tujuan_pembelajaran, alat_bahan, kegiatan_apersepsi, kegiatan_inti, kegiatan_penutup,
indikator_penilaian, version, version_notes`

Kolom lama `class_id, guru_id, asisten_id, date, level` (teks) **tidak dipakai** modul — biarkan `null`
agar tidak menyesatkan pembaca data.

### 2.2 `materi_private` (program Private)
Sama seperti di atas, kecuali nama: `judul` (wajib secara tampilan), `deskripsi`, dan tanpa `title/description`.
Kolom teks lama `level` juga tidak dipakai.

### 2.3 Tabel pendukung
| Tabel | Kolom relevan | Fungsi |
|---|---|---|
| `levels` | `id, kode, detail, order_index` | Level: `Beginner`, `Kiddy`, `Robotic`, `Terapi Wicara`. |
| `sub_levels` | `id, level_id, kode, name, kit_alat, description, is_active, order_index` | Kit/unit. Kit tanpa materi **disembunyikan** dari Silabus. |
| `achievement_sekolah` | `main_achievement, sub_achievement, sub_level_id` | Capaian per **kit**. |
| `achievement_private` | `main_achievement, sub_achievement, materi_id` | Capaian per **materi private**. |
| `pertemuan_kelas` | `school_id, materi_id, guru_id, asisten_id, class_id, tanggal` | Riwayat sekolah (tidak ada `pertemuan_ke`). |
| `pertemuan_private` | `class_id, pertemuan_ke, tanggal, materi_id, teacher_id, jumlah_sesi` | Riwayat privat. |
| `gallery_contents` | `pertemuan_id` / `pertemuan_private_id` | Bukti foto kegiatan (belum ditautkan modul). |

---

## 3. Aturan render yang harus dipatuhi konten

1. **Urutan Silabus**: `order_index` ASC; yang `null` ditaruh paling akhir, lalu `created_at` ASC, lalu `title`.
   Gunakan kelipatan (mis. 10, 20, 30) agar mudah menyisipkan materi.
2. **Kit kosong tidak tampil**; kit hanya muncul bila punya ≥1 materi pada level tersebut.
3. **Deskripsi Silabus dipotong ±150 karakter** (`shortDesc`) — taruh inti di awal.
4. **Pencarian** mencocokkan `title` + `description` (Silabus) dan `title` + `description` + nama kit (Lesson Plan).
   Kolom `detail` **tidak** ikut dicari.
5. **Lesson Plan** menampilkan blok RPP hanya bila kolomnya terisi; `alokasi_waktu` tampil di header.
6. **Explorer** memakai `image_url` (Cloudinary dioptimasi otomatis `f_auto,q_auto`) dan
   `description/deskripsi` untuk kartu misi. Tanpa gambar → ikon fallback.
7. **Achievement** hanya dirender di Lesson Plan: sekolah dicocokkan lewat `sub_level_id` (materi harus
   punya kit), private lewat `materi_id`. Silabus v2.4 **tidak** lagi menampilkan kolom capaian; tetap isi
   `sub_level_id`/`materi_id` agar capaian tidak menggantung (evaluasi versi lama mencatat bug pewarisan B1
   pada achievement ber-`sub_level_id` NULL).
8. **On Progress** dibatasi `limit(60)` per program dan membuang baris yang materinya tidak valid.

---

## 4. Format kolom RPP (penting)

- Isi **satu item per baris** (`\n`). Prefix `-`, `*`, `•`, `1.`, `a.` otomatis dibersihkan.
- **Titik koma (`;`) juga dianggap pemisah** — jangan memakai `;` di tengah kalimat.
- `alokasi_waktu` satu baris singkat, mis. `90 menit (1 sesi)`.
- Kolom kosong membuat section RPP hilang (tanpa placeholder), jadi isi hanya section yang memang ada.
- **Jangan menaruh konten utama di `detail` sebagai JSON.** Modul mendeteksi JSON RPP
  (`is_rpp`, `tujuan_pembelajaran`, `kegiatan_inti`) dan tidak menampilkannya sebagai teks; JSON hanya
  dipakai sebagai *fallback* untuk kolom lain — **kecuali** fase Pendahuluan/Inti/Penutup yang dibaca
  langsung dari kolom mentah (`m.kegiatan_apersepsi`, dst.). Akibatnya RPP ber-JSON bisa menampilkan
  section langkah pembelajaran **kosong**. Simpan konten fase di kolomnya masing-masing.
- `detail` teks bebas tetap berguna sebagai "Detail / Catatan Pembelajaran"; isi `null` bila tidak ada.
- `version` = `1.0`, `version_notes` = catatan revisi (belum dirender, untuk audit).

Contoh isi kolom:

| Kolom | Contoh nilai |
|---|---|
| `alokasi_waktu` | `90 menit (1 sesi)` |
| `tujuan_pembelajaran` | `Peserta mengenal komponen Wedo 2.0` + baris baru + `Peserta merakit mobil sederhana` |
| `alat_bahan` | `Wedo 2.0 set` + baris baru + `Laptop + aplikasi Wedo` |
| `kegiatan_apersepsi` | `Salam dan tanya kabar` + baris baru + `Demonstrasi robot berjalan` |
| `kegiatan_inti` | `Bagikan kit per 2 siswa` + baris baru + `Pandu perakitan langkah 1-5` + baris baru + `Uji coba dan perbaikan` |
| `kegiatan_penutup` | `Refleksi singkat` + baris baru + `Rapikan kit` |
| `indikator_penilaian` | `Menyebutkan 3 komponen utama` + baris baru + `Merakit sesuai instruksi` |

---

## 5. Langkah membuat materi baru

1. **Tentukan program & level** (`materi` untuk sekolah, `materi_private` untuk privat).
2. **Pilih kit** dari `sub_levels` sesuai level. Level `Terapi Wicara` belum punya kit → materi akan
   masuk "Belum Dikategorikan" (atau buat kit dulu).
3. **Cek duplikat** (judul mirip, beda kapitalisasi/spasi) — tidak ada unique constraint di DB.
4. **Tentukan `order_index`** (kelipatan 10) sesuai urutan pedagogis.
5. **Tulis konten** mengikuti §4.
6. **Siapkan gambar** Cloudinary (`image_url`), rasio konsisten.
7. **Insert** memakai lookup level/kit (lihat §6) supaya tidak salah UUID.
8. **Verifikasi** tampilan sebagai `super_admin` (semua level), lalu role terkait.
9. **Catat pertemuan** hanya setelah materi benar-benar diajarkan, agar On Progress/riwayat terisi.

---

## 6. Contoh SQL (jalankan di SQL editor / admin, bukan dari browser)

### 6.1 Cek duplikat
```sql
select id, title, level_id, sub_level_id, order_index
from public.materi
where lower(btrim(title)) = lower(btrim('Nama Robot Baru'));
```

### 6.2 Insert materi sekolah
```sql
insert into public.materi (
  title, description, detail, image_url,
  level_id, sub_level_id, order_index,
  alokasi_waktu, tujuan_pembelajaran, alat_bahan,
  kegiatan_apersepsi, kegiatan_inti, kegiatan_penutup,
  indikator_penilaian, version, version_notes
)
select
  'Nama Robot Baru',
  'Deskripsi singkat untuk kartu & silabus (150 karakter pertama paling penting).',
  null,
  'https://res.cloudinary.com/dmm6avtxd/image/upload/v0000000000/robot-baru.jpg',
  l.id,
  s.id,
  10,
  '90 menit (1 sesi)',
  E'Peserta mengenal komponen utama\nPeserta merakit robot sesuai instruksi',
  E'Kit robot\nLaptop + aplikasi',
  E'Salam dan tanya kabar\nDemonstrasi singkat robot',
  E'Bagikan kit per 2 siswa\nPandu perakitan langkah 1-5\nUji coba dan perbaikan',
  E'Refleksi singkat\nRapikan kit',
  E'Menyebutkan 3 komponen utama\nMerakit sesuai instruksi',
  '1.0',
  null
from public.levels l
left join public.sub_levels s
  on s.level_id = l.id and s.kode = 'Wedo_Plus'
where l.kode = 'Robotic'
returning id, title, level_id, sub_level_id, order_index;
```
> `left join` dipakai agar insert tetap jalan bila kit belum ada; **periksa** `sub_level_id` hasilnya.
> Ganti `s.kode` sesuai kit (mis. `Wedo_std`, `Microbit_Kit`, `RoboKid`, `Coding_Scratch`, `Roblox_Studio`).

### 6.3 Insert materi private
```sql
insert into public.materi_private (
  judul, deskripsi, detail, image_url,
  level_id, sub_level_id, order_index,
  alokasi_waktu, tujuan_pembelajaran, alat_bahan,
  kegiatan_apersepsi, kegiatan_inti, kegiatan_penutup,
  indikator_penilaian, version, version_notes
)
select
  'Nama Robot Private',
  'Deskripsi singkat untuk kartu & silabus.',
  null,
  'https://res.cloudinary.com/dmm6avtxd/image/upload/v0000000000/robot-private.jpg',
  l.id,
  s.id,
  10,
  '60 menit (1 sesi)',
  E'Tujuan 1\nTujuan 2',
  E'Alat 1\nAlat 2',
  E'Apersepsi 1\nApersepsi 2',
  E'Inti 1\nInti 2',
  E'Penutup 1\nPenutup 2',
  E'Indikator 1\nIndikator 2',
  '1.0',
  null
from public.levels l
left join public.sub_levels s
  on s.level_id = l.id and s.kode = 'Wedo_Plus'
where l.kode = 'Robotic'
returning id, judul, level_id, sub_level_id, order_index;
```

### 6.4 Tautkan capaian
```sql
-- Sekolah: capaian berlaku untuk semua materi dalam kit tersebut
insert into public.achievement_sekolah (main_achievement, sub_achievement, level_id, sub_level_id)
select 'Programming', 'Memahami alur program', l.id, s.id
from public.levels l
join public.sub_levels s on s.level_id = l.id and s.kode = 'Wedo_Plus'
where l.kode = 'Robotic';

-- Private: capaian menempel ke satu materi
insert into public.achievement_private (main_achievement, sub_achievement, level_id, materi_id)
values ('Assembly', 'Merakit sesuai instruksi', '<level_uuid>', '<materi_private_uuid>');
```

### 6.5 Catat pertemuan (agar muncul di On Progress)
```sql
-- Sekolah (tidak ada pertemuan_ke)
insert into public.pertemuan_kelas (school_id, materi_id, guru_id, asisten_id, class_id, tanggal)
values ('<school_uuid>', '<materi_uuid>', '<teacher_uuid>', null, '<class_uuid>', '2026-10-01');

-- Private
insert into public.pertemuan_private (class_id, pertemuan_ke, tanggal, materi_id, teacher_id, jumlah_sesi)
values ('<class_private_uuid>', 3, '2026-10-01', '<materi_private_uuid>', '<teacher_uuid>', 1);
```
> `guru_id`/`teacher_id` ber-FK ke `teachers`; `class_id` harus kelas yang benar. Isi hanya untuk
> pertemuan yang benar-benar terjadi.

---

## 7. Checklist sebelum menyimpan

- [ ] `level_id` terisi dan sesuai program (sekolah/private).
- [ ] `sub_level_id` terisi (kecuali sengaja "Belum Dikategorikan").
- [ ] `order_index` unik dalam satu kit dan mencerminkan urutan pedagogis.
- [ ] Tidak ada duplikat judul (termasuk beda kapitalisasi/spasi).
- [ ] `description/deskripsi` mengisi inti di 150 karakter pertama.
- [ ] `image_url` valid (Cloudinary) dan rasio konsisten.
- [ ] Kolom RPP terisi per baris, tanpa `;` di tengah kalimat, tanpa JSON.
- [ ] `detail` hanya berisi catatan manusia (atau `null`).
- [ ] `version` diisi (`1.0`) dan `version_notes` bila revisi.
- [ ] Achievement ditautkan ke kit (`sub_level_id`) atau materi private (`materi_id`), bukan `null`.
- [ ] Pertemuan dicatat hanya bila sudah diajarkan.
- [ ] Diuji tampil sebagai `super_admin` + role terkait (teacher/pic/student).

---

## 8. Bila ingin membuat modul "Buat Materi" di aplikasi

Repo ini statis (tanpa backend/build), modul aktif read-only. Bila fitur create hendak dibuat:

| Keputusan | Rekomendasi |
|---|---|
| Lokasi | Repo **Admin** (`SaepudinAep/robotic---admin`) agar tidak membuka jalur tulis di situs siswa; alternatif: modul baru `materi-editor-module.js` dengan guard `super_admin`. |
| Hak akses | `super_admin` saja untuk tulis; RLS `insert/update/delete` wajib dibuat — filter role di browser bukan kontrol akses. |
| Field form | `title/judul`, `description/deskripsi`, `level_id`, `sub_level_id`, `order_index`, `image_url`, 7 kolom RPP, `version_notes`, dan `detail` (opsional). |
| Validasi | wajib: judul, level, kit; `order_index` integer ≥ 0; panjang deskripsi; URL gambar; cek duplikat judul per level. |
| Pratinjau | Render dengan pola kartu Explorer + blok RPP (lihat `renderPlanDetail`) sebelum simpan. |
| Audit | isi `version`/`version_notes`, dan catat ke `activity_logs` (tabel sudah ada) bila perlu jejak. |
| Hapus | Modul **tidak** memfilter `is_deleted` untuk materi → soft delete akan tetap tampil; gunakan hard delete terkontrol atau tambahkan filter di modul lebih dulu. |

---

## 9. Batasan dokumen

- Fakta kode diambil dari `modules/kurikulum-module.js` (v2.4) dan `modules/explorer-module.js` versi di repo ini.
- `schema.sql` adalah snapshot dan **tidak** memuat kolom RPP/`version`; kolom tersebut dipakai modul dan
  dilaporkan ada (NULL) pada studi 2026-09-04 — verifikasi tipe & keberadaannya di project live.
- Angka inventaris (45 materi sekolah, 50 private, 71/95 `sub_level_id` NULL) berasal dari laporan bertanggal;
  keadaan data bisa sudah berubah.

---

## 10. Import massal via Excel/CSV — bisa?

**Bisa, tetapi bukan "upload file ke tabel".** Supabase/PostgREST tidak menerima file; file harus
di-parse lebih dulu menjadi array JSON, lalu dikirim lewat `insert` / `upsert` / RPC. Di repo ini
**belum ada** parser CSV/XLSX maupun input file (tidak ada referensi `csv`, `xlsx`, atau `type="file"`),
jadi jalur import harus ditambahkan.

### 10.1 Pilihan jalur

| Cara | Alur | Effort | Catatan risiko |
|---|---|---|---|
| **A. Supabase Studio** (Table Editor → Import CSV) | CSV → tabel langsung | Nol kode | Manual, CSV saja, tanpa validasi bisnis, tanpa upsert berbasis judul, rawan duplikat |
| **B. Script lokal** (Node/Python + service_role) | Excel/CSV → validasi → RPC | Sedang | Paling aman & fleksibel untuk impor besar/berulang; key **tidak** boleh ikut ke repo/browser |
| **C. Edge Function + RPC** | Upload di Admin → parse & validasi server → RPC transaksi | Tinggi | Paling rapi untuk operasional; perlu deploy + secret aman |
| **D. Browser langsung** (parse CSV + `supabase.from().upsert`) | File → JSON → REST | Rendah | Butuh RLS tulis; **tidak transaksional** (bisa sukses sebagian), tanpa preview/diff, tidak disarankan untuk massal |

> Repo ini statis (tanpa build/backend). Pola yang sudah dipakai untuk operasi istimewa adalah
> **Edge Function** (`functions/v1/add-user` disebut di `assets/js/config.js`), jadi opsi C konsisten
> dengan arsitektur yang ada.

### 10.2 Kunci untuk update (upsert)

Ini bagian yang paling sering gagal:

- Tanpa `id`/kunci unik, "update" tidak bisa dibedakan dari "insert" → **duplikat** (data saat ini sudah
  punya beberapa duplikat judul).
- Opsi 1: sertakan `id` (UUID) di file → `upsert(rows, { onConflict: 'id' })`; baris tanpa `id` = insert.
- Opsi 2: tambah kolom unik `kode` (mis. `wedo-mobil-01`) + unique index `(level_id, kode)` — lebih ramah
  untuk file yang diedit manusia.
- Rekomendasi: **RPC `import_materi(p_rows jsonb, p_mode text)`** yang me-resolve `level_kode`/`kit_kode`,
  mengecek duplikat judul, dan mengembalikan ringkasan `inserted/updated/skipped/errors` dalam **satu transaksi**.

### 10.3 Aturan format file

- Pisahkan **dua file** (sekolah vs private) karena nama kolom berbeda (`title`/`description` vs
  `judul`/`deskripsi`), atau satu file + kolom `program`.
- Gunakan **kode**, bukan UUID: `level_kode` (`Beginner`/`Kiddy`/`Robotic`/`Terapi Wicara`) dan `kit_kode`
  (`Wedo_Plus`, `Wedo_std`, `Microbit_Kit`, `RoboKid`, `Coding_Scratch`, `Roblox_Studio`). UUID di-resolve saat import.
- **RPP multi-baris**: CSV standar mendukung newline di dalam tanda kutip; di Excel gunakan `Alt+Enter`.
  Bila tool import tidak mendukung, pakai `|` lalu konversi ke newline — pilih **satu** konvensi, jangan campur.
- **Jangan** memakai `;` sebagai pemisah item (renderer ikut memecah `;`).
- Simpan **UTF-8**, delimiter koma. Excel locale Indonesia sering default `;` → ekspor ulang sebagai
  "CSV UTF-8 (comma delimited)" dan pastikan sel multi-baris tetap dalam tanda kutip.
- `.xlsx` butuh library (mis. SheetJS) yang cukup besar; untuk tahap awal minta file disimpan sebagai CSV.
- `image_url` berisi URL final Cloudinary; upload gambar tetap terpisah.

### 10.4 Template siap pakai

| File | Untuk |
|---|---|
| [`templates/materi-sekolah-template.csv`](templates/materi-sekolah-template.csv) | Tabel `materi` (program sekolah) |
| [`templates/materi-private-template.csv`](templates/materi-private-template.csv) | Tabel `materi_private` (program private) |

Kolom `id` boleh kosong (insert); isi `id` bila ingin **update** baris yang sudah ada. Kolom `version`
diisi `1.0`, `version_notes`/`detail` boleh kosong, dan `pdf_url` opsional (lihat §11).

### 10.5 Checklist impor

- [ ] Backup/ekspor tabel `materi`/`materi_private` sebelum update massal.
- [ ] Uji di project **staging** lebih dulu, bukan production.
- [ ] Kode level & kit dikenal semua; tidak ada baris dengan `sub_level_id` NULL yang tidak disengaja.
- [ ] Tidak ada duplikat judul dalam file **dan** terhadap data existing.
- [ ] `order_index` unik per kit (kelipatan 10).
- [ ] Baris multi-baris terbaca utuh (tidak terpotong jadi beberapa baris).
- [ ] Jalankan mode **dry-run** (validasi saja) sebelum commit bila RPC tersedia.
- [ ] Cek hasil: jumlah inserted/updated/skipped + daftar baris gagal.
- [ ] Verifikasi tampilan modul (Silabus + Lesson Plan) setelah import.
- [ ] Jangan pernah menaruh service-role key di file repo/browser; impor massal lewat server/script lokal.

---

## 11. Lampiran PDF opsional per materi

**Status:** tampilan sudah disiapkan di modal detail Explorer (`modules/explorer-module.js`), membaca
kolom `pdf_url`. Selama kolom/file belum ada, blok "Materi PDF" otomatis tersembunyi (null-safe).

### 11.1 Skema (draft migrasi — uji di staging)

```sql
alter table public.materi         add column if not exists pdf_url text;
alter table public.materi_private add column if not exists pdf_url text;

comment on column public.materi.pdf_url is
  'URL/ path PDF lampiran opsional. Kosong = tidak ditampilkan.';
comment on column public.materi_private.pdf_url is
  'URL/ path PDF lampiran opsional. Kosong = tidak ditampilkan.';
```

Tidak perlu index: hanya dibaca bersama baris materi.

### 11.2 Pilihan penyimpanan file

| Opsi | Cara | Nilai plus | Catatan |
|---|---|---|---|
| **Supabase Storage** (rekomendasi) | Bucket `materi-pdf`, upload dari Admin | RLS, kuota terukur, URL publik rapi | Bucket publik = siapa pun dengan link bisa buka |
| **Repo statis** `assets/pdf/` | Commit file, simpan path relatif | Tanpa setup, ikut versi repo | Repo membengkak; setiap ganti PDF harus commit/deploy |
| **Cloudinary `raw/upload`** | Upload PDF ke Cloudinary | CDN cepat | Delivery PDF/ZIP sering **dinonaktifkan** di akun; preset `robopanda-preset` mungkin hanya menerima gambar |

Contoh setup bucket + policy (draft, sesuaikan role):

```sql
insert into storage.buckets (id, name, public)
values ('materi-pdf', 'materi-pdf', true)
on conflict (id) do nothing;

-- Baca publik (bucket publik sudah otomatis); tulis hanya super_admin
create policy "pdf baca publik" on storage.objects
  for select using (bucket_id = 'materi-pdf');

create policy "pdf tulis admin" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'materi-pdf'
    and exists (select 1 from public.user_profiles p
                where p.id = auth.uid() and p.role = 'super_admin')
  );

create policy "pdf ubah admin" on storage.objects
  for update to authenticated
  using (bucket_id = 'materi-pdf'
         and exists (select 1 from public.user_profiles p
                     where p.id = auth.uid() and p.role = 'super_admin'));
```

> Jika PDF tidak boleh diakses publik: buat bucket **private**, lalu sediakan **signed URL** berumur
> pendek lewat Edge Function. Konsekuensinya modal tidak bisa menyimpan URL permanen dan pratinjau
> harus meminta URL baru setiap kali dibuka.

### 11.3 Alur upload → tampil

1. Upload PDF (Admin/Supabase Storage) → dapat URL publik, mis.
   `https://<project>.supabase.co/storage/v1/object/public/materi-pdf/<file>.pdf`.
2. Isi kolom `pdf_url` pada baris materi terkait (SQL/admin). Boleh juga path relatif `assets/pdf/...`.
3. Modul Explorer mengambil `select('*')`, sehingga `pdf_url` ikut tanpa ubah query.
4. Modal menampilkan tombol **Buka PDF** (tab baru) + **Pratinjau** (iframe dimuat hanya saat diklik).
5. Kosongkan `pdf_url` untuk menyembunyikan blok.

### 11.4 Perilaku UI yang sudah diimplementasikan

- Blok `#modal-pdf-block` tersembunyi selama `pdf_url` kosong/invalid.
- URL divalidasi hanya `http(s)` (menolak mis. `javascript:`), memakai `new URL`.
- Tombol **Buka PDF** memakai `target="_blank"` + `rel="noopener noreferrer"`.
- **Pratinjau** membuat `<iframe loading="lazy">` hanya ketika diklik (hemat kuota & tidak memperlambat modal).
- Ganti materi dalam modal yang sama akan mereset pratinjau (tidak ada PDF "nyangkut").

**Catatan mobile:** iframe PDF tidak konsisten di iOS Safari / sebagian browser Android (blank atau
terunduh). Karena itu tombol "Buka PDF" adalah jalur utama; pratinjau hanya pelengkap.

### 11.5 Kurikulum (Lesson Plan)

Tab Lesson Plan memakai `select` kolom eksplisit. Untuk menampilkan PDF di sana, tambahkan `pdf_url`
ke select materi/materi_private **setelah** kolom dibuat, lalu render tombol di header RPP
(`renderPlanDetail`). Jangan menambah kolom ke `select` sebelum migrasi dijalankan — query akan gagal
dan seluruh modul error.

### 11.6 Checklist

- [ ] Migrasi `pdf_url` diuji di staging (kedua tabel).
- [ ] Bucket/objek storage & policy diuji dengan role nyata (anon, student, super_admin).
- [ ] PDF ≤ 10 MB, sudah dikompres, nama file unik/berversi (hindari cache lama).
- [ ] URL diisi hanya `http(s)`; tidak ada PDF sensitif di bucket publik.
- [ ] Uji modal di desktop + HP (tombol buka harus tetap bekerja walau pratinjau gagal).
- [ ] Kosongkan `pdf_url` bila lampiran dicabut.
- [ ] Pertimbangkan audit ringan (mis. `activity_logs`) saat mengganti lampiran.



