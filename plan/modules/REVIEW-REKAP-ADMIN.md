# Review Modul Rekap Absensi — Panel Admin

> Objek: `modules/rekap-absensi.js` di repo **`SaepudinAep/robotic---admin`** (branch `main`, 465 baris / 22.554 byte),
> entry point `assets/js/main.js` (272 baris), `main.html`, dan snapshot `schema.sql` repo admin.
> Diperiksa: 2026-12-18. Tidak ada perubahan yang dilakukan pada repo admin/database.

## 1. Alur fungsi yang diperiksa

```
main.html → assets/js/main.js (role gate super_admin/teacher/pic)
   → menu_categories/app_menus (filter role di klien)
   → import(`../../modules/rekap-absensi.js?v=...`) → init(canvas)
        → isiDropdownTahunAjaran() → semester → kelas
        → TAMPILKAN → handleLoadRekap()
             → isiDropdownPertemuan(class) → loadRekapAbsensi()
        → tab: Absensi | Pembelajaran | Silabus/Materi
        → Export Excel (XLSX) | Cetak (window.print)
```

| Bagian | Lokasi | Fungsi |
|---|---|---|
| `init(canvas)` | :15 | Skeleton UI, bind event, isi tahun ajaran. **Tidak menerima/memakai profil user.** |
| Dropdown tahun/semester/kelas | :146–192 | `academic_years`, `semesters`, `classes` (semua kelas pada tahun/semester itu). |
| `handleLoadRekap` | :195–216 | Data kelas (`classes.jadwal`, `schools.name`), tampilkan header/kontrol, load tab Absensi. |
| `isiDropdownPertemuan` | :218–234 | `pertemuan_kelas` per kelas, urut tanggal naik, label `P1..Pn`. |
| `getPertemuanSlice` | :248–259 | Ambil ulang semua pertemuan, auto-swap bila rentang terbalik, tolak ID basi. |
| `loadRekapAbsensi` | :276–320 | Matriks siswa × pertemuan dengan `attendance.status`. |
| `loadRekapPembelajaran` | :322–368 | Matriks dengan `attendance.sikap` & `fokus`. |
| `loadRekapMateri` | :373–424 | Daftar materi terajarkan (`materi.title/description/detail`). |
| `setupEvents` | :439–465 | Tab, kembali, cetak, export Excel. |

## 2. Temuan (prioritas)

### P0 — bisa membuat laporan salah/kosong

| # | Temuan | Bukti | Dampak |
|---|---|---|---|
| **R0.1** | **Tidak ada paginasi/limit eksplisit** untuk `attendance` dan `students`. PostgREST membatasi jumlah baris (default Supabase 1000). Matriks butuh `jumlah_siswa × jumlah_pertemuan` sel. | `loadRekapAbsensi` :294–295; `loadRekapPembelajaran` :341–342 | Kelas besar / rentang panjang (>1000 baris) terpotong **tanpa error** → sel tampil `-` dan rekap tidak lengkap |
| **R0.2** | **`.in('pertemuan_id', [...])` dengan puluhan/ratusan ID** dikirim sebagai query string GET. | :294, :341, :390 | Rentang panjang bisa melebihi batas URL → request 400; rekap gagal total |
| **R0.3** | **Upsert input absensi bergantung pada unique index `(pertemuan_id, student_id)` yang tidak terlihat di snapshot skema.** | `absensi-harian.js:770` (`upsert(..., { onConflict: 'pertemuan_id, student_id' })`); `schema.sql:93–106` tidak mencantumkan unique | Bila index tidak ada di DB live, simpan absensi gagal (`42P10`), sehingga rekap selalu kosong/stale |

**Verifikasi wajib sebelum menyalahkan rekap:**

```sql
-- 1) pastikan unique index untuk upsert absensi
select indexname, indexdef
from pg_indexes
where schemaname = 'public' and tablename = 'attendance';

-- 2) bandingkan jumlah sel yang diharapkan vs baris attendance
select count(*) as attendance_rows
from public.attendance a
join public.pertemuan_kelas p on p.id = a.pertemuan_id
where p.class_id = '<class_uuid>';
```

### P1 — kebenaran & akses

| # | Temuan | Bukti | Dampak |
|---|---|---|---|
| **R1.1** | **Tidak ada scoping sekolah/level di modul.** Dropdown kelas memuat **semua** `classes` pada tahun+semester; `init(canvas)` mengabaikan profil. | :15, :183 | Guru/PIC dapat melihat kelas sekolah lain bila RLS tidak ketat. Menu yang disembunyikan bukan kontrol akses |
| **R1.2** | **Route bisa dipanggil langsung.** `window.loadAdminModule` diekspos global; guard hanya di menu. | `main.js:273`, menu filter `main.js:118–148` | Pengguna login (teacher/pic) bisa `loadAdminModule('rekap-absensi', ...)` tanpa menu; otorisasi sepenuhnya bergantung RLS |
| **R1.3** | **Tidak ada total/agregat.** Tab "Absensi" hanya matriks; tidak ada jumlah hadir/alpa/belum dinilai maupun persentase. | :276–320 | "Rekapitulasi" tidak menjawab kebutuhan laporan ringkas; harus hitung manual dari Excel |
| **R1.4** | **Duplikat absensi tidak terdeteksi.** `map[student][pertemuan]` menimpa baris sebelumnya (last-wins). | :299–303, :345–349 | Bila unique index tidak ada, nilai terakhir menang tanpa peringatan |
| **R1.5** | **Label fokus salah.** `ikonSikap()` (skala 0–5: ❌🤐🙈🙂👀🌀) dipakai untuk `fokus` yang skala aslinya 0–3: ❌😶🙂🔥. | :270–274, :362; pembanding `absensi-harian.js:21–23` | Fokus 1 tampil 🤐 (harusnya 😶), fokus 3 tampil 🙂 (harusnya 🔥) — laporan menyesatkan. **Status: ✅ diperbaiki** (lihat §6) |

### P2 — kualitas laporan

| # | Temuan | Bukti | Dampak |
|---|---|---|---|
| **R2.1** | Filter `is_active = true` pada siswa berlaku untuk **semua** semester. | :293, :340 | Rekap semester lalu kehilangan siswa yang sudah nonaktif/lulus → laporan historis berubah |
| **R2.2** | `uraian` memakai `description \|\| detail` tanpa parsing/truncate. `detail` bisa berisi JSON RPP. | :394–399 | Kolom "Uraian singkat" bisa menampilkan JSON mentah/teks sangat panjang |
| **R2.3** | Error handling kasar: `alert("... " + err.message)`, dropdown gagal hanya `console.error`, `.single()` kelas tanpa cek error. | :150, :196–200, :288, :296 | Pesan membocorkan detail internal; UI diam saat gagal |
| **R2.4** | Tidak ada loading state/empty state; tombol bisa diklik berulang. | :195–424 | Request ganda, UI terasa hang |
| **R2.5** | Data diambil ulang 3× (tiap tab) termasuk `getPertemuanSlice` yang menarik **semua** pertemuan kelas. | :248, :287, :334, :383 | Boros kuota/lambat pada kelas dengan banyak sesi |
| **R2.6** | Urutan pertemuan hanya `tanggal`; beberapa pertemuan di tanggal sama tidak deterministik. Label `P1..Pn` = indeks array, bukan nomor pertemuan. | :219, :249–258 | Rentang bisa menunjuk sesi yang salah saat tanggal sama |
| **R2.7** | `formatTanggal` memakai `new Date('YYYY-MM-DD')` (UTC) + locale. | :237–240 | Potensi geser hari di zona waktu tertentu (WIB aman) |

### P3 — kecil / kerapian

| # | Temuan | Bukti | Dampak |
|---|---|---|---|
| **R3.1** | Export Excel memilih tabel aktif lewat `[style*='block']`; caption/legenda tidak ikut; nama file generik. | :454–464 | Rapuh bila inline style berubah; hasil Excel kurang informatif |
| **R3.2** | Wrapper `#report-area` memakai `overflow-x:auto` dan tidak di-reset di `@media print`. | :78, :131–136 | Tabel lebar bisa terpotong saat cetak/PDF |
| **R3.3** | Urutan siswa `order('grade').order('name')` → grade teks diurutkan leksikografis. | :293, :340 | Urutan kelas tampak tidak natural (mis. "10" sebelum "2") |
| **R3.4** | `ikonAbsensi` mengasumsikan status `'0'/'1'/'2'`; nilai lain (mis. `'hadir'`) jadi `-` tanpa peringatan. | :263–267 | Perubahan format data di hulu membuat laporan kosong tanpa alarm |

### Yang sudah baik

- `escapeHtml` dipakai konsisten untuk nama siswa, judul materi, dan uraian.
- Rentang pertemuan ditangani: auto-swap bila terbalik dan menolak ID basi (`getPertemuanSlice`).
- Legenda ikon disediakan; hanya siswa aktif yang dihitung (default operasional).
- Tiga tab laporan + cetak landscape + export Excel; CSS print memisahkan `.no-print`.

## 3. Rekomendasi perbaikan (prioritas eksekusi)

1. **Pastikan index upsert ada** (setelah membersihkan duplikat):
   ```sql
   -- cek duplikat dulu
   select pertemuan_id, student_id, count(*)
   from public.attendance
   group by 1,2 having count(*) > 1;

   create unique index if not exists attendance_pertemuan_student_uidx
     on public.attendance (pertemuan_id, student_id);
   ```
2. **Chunk + paginasi** agar tidak terpotong/URL kebanjiran:
   ```js
   const CHUNK = 100;
   const att = [];
   for (let i = 0; i < ids.length; i += CHUNK) {
     const { data, error } = await supabase.from('attendance')
       .select('student_id, pertemuan_id, status, sikap, fokus')
       .in('pertemuan_id', ids.slice(i, i + CHUNK))
       .range(0, 4999);           // atau loop range sampai habis
     if (error) throw error;
     att.push(...(data || []));
   }
   ```
3. **Tambahkan total**: per pertemuan (✅/❌/⬜) dan per siswa (hadir, alpa, belum dinilai, %), di footer tabel + ikut Excel.
4. **Perbaiki label fokus** dengan skala sendiri:
   ```js
   const FOKUS = { 0:'❌', 1:'😶', 2:'🙂', 3:'🔥' };
   const ikonFokus = v => (v === undefined || v === null) ? '-' : (FOKUS[v] ?? '-');
   ```
5. **Scope & guard**:
   - `init(canvas, profile)` lalu filter dropdown kelas: `pic` → `school_id`; `teacher` → level/kelas yang diizinkan; `super_admin` semua.
   - Di `main.js`, tambahkan allowlist route→role (jangan hanya menyembunyikan menu).
6. **Siswa historis**: sediakan opsi "tampilkan siswa nonaktif" atau filter `is_active` hanya untuk semester berjalan.
7. **Uraian materi**: truncate ±160 karakter dan lewati JSON RPP (pola `parseRppJson` seperti modul Kurikulum website).
8. **UX**: disable tombol saat memuat, tampilkan skeleton/empty state, ganti `alert(err.message)` dengan pesan ramah + log console.
9. **Cetak/Excel**: `@media print { #report-area { overflow: visible !important; } }`; pilih tabel lewat `id` section aktif; nama file `Rekap_<kelas>_<semester>.xlsx`.

## 4. Uji minimal saat staging

1. Kelas kecil (mis. 5 siswa × 3 pertemuan): jumlah sel = 15; cocokkan dengan DB.
2. Kelas besar / rentang >1000 baris: pastikan **tidak** ada sel `-` palsu.
3. Rentang 100+ pertemuan: request tidak 400; hasil lengkap.
4. Siswa tanpa record, status `0`, `1`, `2`: tampil `-`, `⬜`, `✅`, `❌`.
5. Fokus 0–3: `❌ 😶 🙂 🔥` (bukan ikon sikap).
6. Duplikat `(pertemuan_id, student_id)` di DB: terdeteksi/dirapikan, bukan last-wins.
7. Siswa nonaktif pada semester lalu: muncul (atau ada opsi menampilkannya).
8. Login sebagai `teacher`/`pic`: hanya kelas dalam scope; panggil `window.loadAdminModule('rekap-absensi', ...)` langsung → tetap ditolak oleh RLS/guard.
9. Cetak PDF landscape: tidak terpotong; Excel tiap tab berisi header + total (bila ditambahkan).

## 5. Batasan review

- Yang diperiksa adalah kode di branch `main` per 2026-12-18 dan **snapshot** `schema.sql`; RLS/policy serta unique index live **belum** diverifikasi.
- Nomor baris merujuk file `modules/rekap-absensi.js` (465 baris) pada commit yang diunduh saat review.
- Menu/role (`app_menus.allowed_roles`) ada di database; tidak diperiksa di sini.

## 6. Log perbaikan

### 2026-12-18 — Grading huruf A–E untuk sikap & fokus

**File:** `modules/rekap-absensi.js` (repo admin, branch `main`, belum di-commit).

| Perubahan | Detail |
|---|---|
| Helper baru | `GRADE_SIKAP`, `GRADE_FOKUS`, `gradeBadge()`, `nilaiSikap()`, `nilaiFokus()` menggantikan `ikonSikap()`. |
| Mapping sikap (0–5) | **5=A · 4=B · 3=C · 2=D · 1=E · 0=E** |
| Mapping fokus (0–3) | **3=A · 2=B · 1=C · 0=D** (skala 4 tingkat → huruf E tidak muncul di fokus) |
| Tampilan sel | Dua badge huruf (Sikap lalu Fokus) dengan warna A hijau, B biru, C kuning, D oranye, E merah, `-` abu-abu. |
| Aksesibilitas | `title` berisi nilai asli + huruf, mis. `Sikap: 4 (B)`; `-` diberi judul `tanpa data`. |
| Legenda | Caption tab Pembelajaran diganti menjadi tabel konversi sikap & fokus. |
| Cetak | `print-color-adjust: exact` agar warna badge tetap saat print/PDF. |
| Nilai tak dikenal | Ditampilkan `-` dengan tooltip nilai mentah (tidak menebak). |

**Validasi:** `node --check` → `EXIT=0`; uji ekstraksi blok kode (nilai 0–5 sikap, 0–3 fokus, `null`, `undefined`, nilai 9) menghasilkan huruf sesuai mapping dan tidak error. Modul dimuat admin dengan `?v=Date.now()`, jadi tidak perlu bump versi cache.

**Catatan:** R1.5 selesai. Temuan lain (R0.1–R0.3, R1.1–R1.4, R2.x, R3.x) **masih terbuka**.



