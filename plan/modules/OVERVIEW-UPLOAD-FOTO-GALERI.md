# Overview — Fitur Upload Foto Galeri (dan kendalanya)

> Objek: `modules/gallery-module.js` (v6.4), `assets/js/config.js`, snapshot `gallery_contents` di
> `plan/database/schema.sql`, dan laporan data 2026-09-04.
> Catatan: dokumen ini menjawab **overview/kendala fitur upload foto**. Jika "overview" yang dimaksud
> adalah halaman Home/Explorer, lihat §6.

## 1. Kondisi saat ini (fakta kode)

| Aspek | Kondisi |
|---|---|
| Modul galeri | **Read-only**: memilih kelas → sesi pertemuan → grid foto. Tidak ada `input type="file"`, `FormData` upload, atau `insert` ke DB. |
| Sumber foto | `gallery_contents.file_url` (Cloudinary), ditampilkan via transformasi `w_250/q_auto/f_auto` (grid) dan `w_800`/`w_1280` + watermark (modal/HD). |
| Filter tampil | `.eq(pertemuan_id` / `pertemuan_private_id`) + `.eq('is_published', true)` + `.eq('is_deleted', false)`. |
| Konteks | `school` → `pertemuan_kelas` + `classes`; `private` → `pertemuan_private` + `class_private`. |
| Filter semester | Hanya untuk konteks sekolah (`classes.semester_id` mengikuti `semesters`). |
| Peran | `super_admin`/`teacher`/`pic` memilih kelas; siswa terkunci ke kelasnya; guest tanpa kelas tidak melihat apa pun. |
| Media lain | `media_type = 'youtube'` ditampilkan berbeda (ikon YouTube, bukan file gambar). |
| Konfigurasi upload | `cloudinaryConfig` berisi `cloudName` + **unsigned** `uploadPreset: 'robopanda-preset'` dan `uploadUrl`. Belum dipakai untuk upload. |

## 2. Kendala utama (blocker) sebelum fitur upload dibuat

| # | Kendala | Dampak | Mitigasi |
|---|---|---|---|
| 1 | **Tidak ada jalur tulis** — tidak ada kode insert & tidak ada policy tulis `gallery_contents` | Upload mustahil dari UI saat ini | Tambah Edge Function/RPC `gallery_add_photos` (server-side) + grant/policy tulis yang sempit |
| 2 | **Preset Cloudinary unsigned** | Siapa pun yang tahu preset bisa upload (spam/kuota) | Batasi preset: folder, format, max size, transformations; atau pindah ke **signed upload** via Edge Function |
| 3 | **Gate publikasi** `is_published = true` (default `false`) | Foto terupload tetap **tidak muncul** di galeri | Alur eksplisit: upload → draft → publish oleh guru/admin |
| 4 | **Relasi wajib** `pertemuan_id`/`pertemuan_private_id` | Foto tanpa sesi tidak akan pernah tampil (query memfilter kolom itu) | Upload selalu dari konteks sesi terpilih; validasi sesi milik kelas yang berhak |
| 5 | **Privasi anak** (foto siswa) | Risiko hukum/reputasi bila bocor | Consent, akses terbatas, watermark (sudah ada), strip EXIF/GPS, hak hapus, jangan tampilkan nama |
| 6 | **Format & ukuran** (HEIC iPhone, foto >10 MB) | Gagal upload / kuota cepat habis | Batasi tipe & ukuran, kompres di klien, konversi HEIC, `q_auto` |
| 7 | **Konsistensi metadata** (`public_id`, `cloudinary_account_id`, `media_type`, `class_id`) | Data sulit dirawat, duplikat, akun Cloudinary tidak terpakai | Simpan `public_id` unik, isi FK akun, validasi `media_type`, samakan `class_id` dengan sesi |
| 8 | **Tidak ada mekanisme hapus** | Foto salah/bermasalah tetap tampil | Soft delete `is_deleted = true` (modul sudah memfilter) |
| 9 | **Role & guard UI** | Siswa bisa mencoba memanggil endpoint upload | Guard UI **dan** RLS/RPC; siswa read-only |
| 10 | **Media YouTube** | Jalur upload file tidak berlaku | Pisahkan mode: file → Cloudinary; YouTube → simpan URL + `media_type='youtube'` |
| 11 | **Kuota & biaya** | Cloudinary free credit habis karena foto mentah | Upload versi terkompresi, transformasi di delivery, pantau `cloudinary_accounts.current_usage_gb` |
| 12 | **UX mobile** | Upload banyak foto di lapangan sering gagal | Multi-select, progress per file, retry, lanjut walau sebagian gagal |

## 3. Arsitektur yang disarankan

```
[Guru/Admin pilih kelas + sesi]
        │
        ├─ Upload file → Cloudinary (preset terbatas / signed via Edge Function)
        │        └─ dapat secure_url + public_id
        │
        └─ RPC gallery_add_photos(p_pertemuan_id, p_pertemuan_private_id, p_items jsonb)
                 ├─ cek role (super_admin/teacher/pic) & sesi milik kelas yang berhak
                 ├─ validasi media_type/file_url
                 ├─ insert baris (is_published=false, is_deleted=false)
                 └─ kembalikan ringkasan sukses/gagal
[Publish] → super_admin/guru set is_published=true → tampil di galeri
```

Prinsip: **upload ≠ tayang**. Semua foto masuk sebagai draft; publikasi terpisah agar bisa ditinjau
(terutama foto yang memuat wajah anak).

## 4. Checklist implementasi

- [ ] Kebijakan privasi/consent foto siswa disepakati sebelum fitur dibuka.
- [ ] Preset Cloudinary dibatasi (folder wajib, format `jpg/png/webp`, max 10 MB) atau signed upload.
- [ ] RPC/Edge Function upload + validasi role & sesi; tidak ada service-role key di browser.
- [ ] `gallery_contents` punya policy tulis sempit (hanya lewat fungsi/role berwenang).
- [ ] Upload selalu membawa `pertemuan_id` **atau** `pertemuan_private_id` (tidak keduanya).
- [ ] Default `is_published=false`; publish terpisah dan tercatat (`updated_by`/audit).
- [ ] `public_id` disimpan dan dicek duplikat; `cloudinary_account_id` diisi.
- [ ] Soft delete (`is_deleted=true`) tersedia; tidak hard delete.
- [ ] Strip EXIF/GPS; watermark tetap dipakai untuk versi publik.
- [ ] Uji mobile: multi-upload, gagal sebagian, retry, ukuran besar, HEIC.
- [ ] Uji role: siswa tidak bisa upload; guru hanya kelasnya; PIC hanya sekolahnya.
- [ ] Pantau kuota Cloudinary (dan tabel `cloudinary_accounts`).

## 5. Uji minimal sebelum rilis

1. Upload 1 foto sebagai guru ke sesi kelasnya → baris draft muncul, **tidak** tampil di galeri.
2. Publish → foto tampil hanya untuk kelas/sesi tersebut.
3. Upload dengan `pertemuan_id` milik kelas lain → ditolak.
4. Upload sebagai siswa → ditolak (UI + server).
5. Upload file > batas / tipe salah → ditolak dengan pesan jelas.
6. Soft delete → hilang dari galeri, baris tetap ada.
7. Foto tanpa consent (kebijakan) tidak boleh dipublish.

## 6. Jika yang dimaksud "overview" adalah halaman Home/Explorer

Halaman Home (`explorer-module.js`) adalah ringkasan misi (level, misi aktif, kartu materi) dan
**bukan** tempat yang tepat untuk upload foto: tidak ada konteks sesi/kelas di sana. Upload sebaiknya
di modul Galeri (atau panel Admin), karena butuh `pertemuan_id`/`pertemuan_private_id`.
Dampak tambahan bila upload ditempel di Home: beban query bertambah (Home sudah memuat banyak level +
misi) dan guard role jadi lebih berisiko.

## 7. Batasan dokumen

- Fakta kode dari versi repo saat ini; skema `gallery_contents` dari snapshot, bukan verifikasi live.
- Kebijakan RLS live belum diketahui; asumsi "belum ada policy tulis" berasal dari tidak adanya kode
  tulis dan tidak adanya migrasi galeri di repo — **verifikasi di Supabase**.

