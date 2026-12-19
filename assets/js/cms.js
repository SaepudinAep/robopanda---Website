/**
 * Project: Robopanda Website
 * File: assets/js/cms.js
 * Pembaca konten landing page (published-only + fallback statis).
 *
 * Prinsip:
 *  - Hanya membaca setting `is_public = true` dan konten `is_published = true`.
 *    RLS dan constraint database mewajibkan persetujuan untuk testimoni terbit.
 *  - Bila Supabase gagal/kosong, kembalikan FALLBACK statis agar halaman tetap tampil.
 *  - JANGAN membaca tabel `leads` dari halaman publik.
 *  - Selalu escape teks (escapeHtml di utils.js) sebelum render ke innerHTML.
 *
 * Skema CMS dikelola oleh plan/database/migrations/landing-cms-all-in-one.sql.
 * Jika skema belum diterapkan di suatu environment, fungsi menggunakan FALLBACK.
 */
import { supabase } from './config.js';

const LEAD_SOURCE = 'landing';

// Fallback statis — ganti dengan data final sebelum publikasi.
export const FALLBACK = {
    settings: {
        hero_headline: 'Tempat Anak Belajar Merakit Robot & Berpikir Kreatif',
        hero_subheadline: 'Kelas robotik interaktif untuk usia 5-15 tahun. Belajar merakit, memprogram, dan memamerkan karya robot sendiri.',
        cta_primary_label: 'Coba Kelas Gratis',
        cta_primary_url: 'https://wa.me/6281234567890',
        whatsapp_number: '6281234567890',
        contact_email: 'halo@robopanda.id',
        seo_title: 'Robopanda Robotic - Sekolah Robotik Interaktif untuk Anak',
        seo_description: 'Belajar merakit, memprogram, dan memamerkan karya robot. Kurikulum berjenjang untuk usia 5-15 tahun.',
        og_image_url: 'https://res.cloudinary.com/dmm6avtxd/image/upload/Robopanda-Education_zwx0bm.png',
    },
    programs: [
        { name: 'Kiddy', age_range: 'Usia 5-7 tahun', emoji: '\ud83e\uddf9', highlights: ['Mengenal komponen', 'Merakit robot sederhana', 'Melatih logika dasar'] },
        { name: 'Beginner', age_range: 'Usia 8-11 tahun', emoji: '\u2699', highlights: ['Dasar sensor & aktuator', 'Pemrograman blok', 'Proyek robot bergerak'] },
        { name: 'Robotic', age_range: 'Usia 12-15 tahun', emoji: '\ud83e\udd16', highlights: ['Pemrograman teks (Arduino/Python)', 'Robotika & otomasi', 'Persiapan kompetisi'] },
    ],
    faqs: [
        { question: 'Untuk usia berapa kelas robotik ini?', answer: 'Mulai usia 5-15 tahun, terbagi dalam jenjang Kiddy, Beginner, dan Robotic.' },
        { question: 'Apakah ada kelas trial gratis?', answer: 'Ya, kami menyediakan kelas trial gratis untuk mencoba merakit robot.' },
        { question: 'Apakah anak perlu membawa robot sendiri?', answer: 'Tidak perlu. Semua kit dan perangkat disediakan di kelas.' },
    ],
    testimonials: [
        { quote: 'Anak saya jadi lebih percaya diri dan senang bercerita soal robot yang ia rakit.', author_name: 'Ibu Rina', author_role: 'Orang tua siswa', rating: 5 },
        { quote: 'Kurikulumnya jelas bertahap. Anak saya sekarang bisa membuat robot sendiri.', author_name: 'Bapak Andi', author_role: 'Orang tua siswa', rating: 5 },
    ],
    partners: [],
};

// Ambil baris aman; null menandakan gagal (pemicu fallback).
async function safeSelect(table, query) {
    try {
        const { data, error } = await query;
        if (error) throw error;
        return data ?? [];
    } catch (e) {
        console.warn('[cms] gagal memuat ' + table + ':', e && e.message ? e.message : e);
        return null;
    }
}

export async function getSettings() {
    const rows = await safeSelect('landing_settings',
        supabase.from('landing_settings').select('key,value').eq('is_public', true));
    if (!rows) return { ...FALLBACK.settings };
    return { ...FALLBACK.settings, ...Object.fromEntries(rows.map((r) => [r.key, r.value])) };
}

export async function getPrograms() {
    const rows = await safeSelect('landing_programs',
        supabase.from('landing_programs').select('id,level_id,name,age_range,description,highlights,emoji,order_index').eq('is_published', true).order('order_index', { ascending: true }));
    return rows ?? FALLBACK.programs;
}

export async function getFaqs() {
    const rows = await safeSelect('landing_faqs',
        supabase.from('landing_faqs').select('id,question,answer,order_index').eq('is_published', true).order('order_index', { ascending: true }));
    return rows ?? FALLBACK.faqs;
}

export async function getTestimonials() {
    const rows = await safeSelect('landing_testimonials',
        supabase.from('landing_testimonials').select('id,quote,author_name,author_role,rating,avatar_url').eq('is_published', true).order('order_index', { ascending: true }));
    return rows ?? FALLBACK.testimonials;
}

export async function getPartners() {
    const rows = await safeSelect('landing_partners',
        supabase.from('landing_partners').select('id,name,logo_url,website_url,order_index').eq('is_published', true).order('order_index', { ascending: true }));
    return rows ?? FALLBACK.partners;
}

export async function getHeroSlides() {
    const rows = await safeSelect('landing_hero_slides',
        supabase.from('landing_hero_slides').select('id,image_url,alt_text,caption,order_index,crop_x,crop_y,crop_zoom').eq('is_published', true).order('order_index', { ascending: true }));
    if (rows !== null) return rows;

    const legacyRows = await safeSelect('landing_hero_slides',
        supabase.from('landing_hero_slides').select('id,image_url,alt_text,caption,order_index').eq('is_published', true).order('order_index', { ascending: true }));
    return legacyRows?.map(slide => ({ ...slide, crop_x: 50, crop_y: 50, crop_zoom: 100 })) ?? [];
}

// Muat semua konten publik sekaligus (paralel).
export async function getAllLandingContent() {
    const [settings, programs, faqs, testimonials, partners, heroSlides] = await Promise.all([
        getSettings(), getPrograms(), getFaqs(), getTestimonials(), getPartners(), getHeroSlides(),
    ]);
    return { settings, programs, faqs, testimonials, partners, heroSlides };
}

// Kirim lead (form konsultasi). Hanya insert; wajib consent.
export async function submitLead(payload) {
    if (!payload || !payload.consent) {
        throw new Error('Persetujuan privasi wajib dicentang.');
    }
    const { error } = await supabase.from('leads').insert({
        name: payload.name,
        phone: payload.phone ?? null,
        email: payload.email ?? null,
        message: payload.message ?? null,
        source: LEAD_SOURCE,
        consent: true,
    });
    if (error) throw error;
    return true;
}