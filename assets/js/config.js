// config.js
import { createClient } from 'https://cdn.jsdelivr.net/npm/@supabase/supabase-js/+esm';

export const supabaseUrl = 'https://aedtrwpomswdqxarvsrg.supabase.co';
export const supabaseKey = 'sb_publishable_QXwMaSw5_11T2BpcWetm2A_hTgZeAsf';

// ============================================================
// "Ingat saya" (Remember Me)
// Preferensi disimpan terpisah dari token sesi:
//   - 'true'  -> sesi di localStorage    (tetap login walau browser ditutup)
//   - 'false' -> sesi di sessionStorage  (logout otomatis saat tab/browser ditutup)
// Default (belum dipilih) = INGAT (localStorage) agar perilaku lama tetap sama.
// ============================================================
export const REMEMBER_KEY = 'rp_remember_me';

const rememberStorage = {
    getItem(key) {
        return localStorage.getItem(REMEMBER_KEY) === 'false'
            ? sessionStorage.getItem(key)
            : localStorage.getItem(key);
    },
    setItem(key, value) {
        if (localStorage.getItem(REMEMBER_KEY) === 'false') {
            localStorage.removeItem(key);
            sessionStorage.setItem(key, value);
        } else {
            sessionStorage.removeItem(key);
            localStorage.setItem(key, value);
        }
    },
    removeItem(key) {
        localStorage.removeItem(key);
        sessionStorage.removeItem(key);
    }
};

// Simpan pilihan "Ingat saya" SEBELUM login agar token sesi masuk ke storage yang tepat.
export function setRememberMe(remember) {
    localStorage.setItem(REMEMBER_KEY, remember ? 'true' : 'false');
}

export const supabase = createClient(supabaseUrl, supabaseKey, {
    auth: {
        persistSession: true,     // simpan sesi (via storage adapter kustom)
        autoRefreshToken: true,   // perpanjang token otomatis
        detectSessionInUrl: true, // dukung link OAuth / magic-link
        storage: rememberStorage  // routing localStorage vs sessionStorage
    }
});

// Tambahkan settingan Cloudinary di sini
export const cloudinaryConfig = {
    cloudName: 'dmm6avtxd',
    uploadPreset: 'robopanda-preset',
    // URL otomatis mengikuti cloudName di atas
    get uploadUrl() {
        return `https://api.cloudinary.com/v1_1/${this.cloudName}/image/upload`;
    }
};

///https://aedtrwpomswdqxarvsrg.supabase.co/functions/v1/add-user