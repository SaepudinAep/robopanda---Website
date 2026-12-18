# 🗄️ Arsip Generasi Lama (Legacy)

Folder [`../../_legacy/`](../../_legacy/) berisi salinan aplikasi generasi lama yang telah dinonaktifkan
karena duplikat dengan sistem modular baru ([`app.html`](../../app.html) + `modules/*.js`).

## Isi

| File | Status | Alasan |
|---|---|---|
| [`explorer.js`](../../_legacy/explorer.js) | Diarsipkan | Import `./config.js` root tidak ada → layar putih di fresh clone. Logika aktif ada di [`modules/explorer-module.js`](../../modules/explorer-module.js). |
| [`index.js`](../../_legacy/index.js) | Diarsipkan | Versi SPA lama, import `./config.js` root rusak. Digantikan [`assets/js/index.js`](../../assets/js/index.js). |
| [`gallery-module.js`](../../_legacy/gallery-module.js) | Diarsipkan | Stub `console.log`, grid kosong. Digantikan [`modules/gallery-module.js`](../../modules/gallery-module.js). |
| [`style_explorer.css`](../../_legacy/style_explorer.css) | Diarsipkan | Salinan lama dengan isi berbeda dari [`assets/css/style_explorer.css`](../../assets/css/style_explorer.css). |
| [`explorer.html.snapshot.html`](../../_legacy/explorer.html.snapshot.html) | Snapshot | Markup asli sebelum root `explorer.html` dijadikan halaman pengalih ke `app.html`. |
| [`learning.html.snapshot.html`](../../_legacy/learning.html.snapshot.html) | Snapshot | Versi lama halaman belajar; halaman aktif ada di [`learning.html`](../../learning.html) dan ditautkan oleh `scratch/*.html`. |

## Aturan

- Jangan mengedit file arsip untuk perubahan produk — gunakan sebagai referensi/debugging saja.
- Titik masuk aplikasi saat ini: [`app.html`](../../app.html) → [`assets/js/index.js`](../../assets/js/index.js) → modul aktif di [`modules/`](../../modules/). Landing page ada di [`index.html`](../../index.html).
