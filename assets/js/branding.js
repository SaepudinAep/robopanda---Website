/**
 * Project: Robopanda Website
 * File: assets/js/branding.js
 *
 * Membaca aset branding dari tabel `site_branding` (dikelola panel admin)
 * lalu menerapkannya ke favicon, logo, dan meta OG. Bila tabel/DB tidak
 * tersedia, halaman tetap memakai aset statis di HTML (fallback).
 */

import { supabase } from './config.js';

const CACHE_KEY = 'rp_site_branding_v1';
const CACHE_TTL = 2 * 60 * 1000; // 2 menit

const FALLBACK = {
    logo_url: 'https://res.cloudinary.com/dmm6avtxd/image/upload/Robopanda-Education_zwx0bm.png',
    favicon_url: 'https://res.cloudinary.com/dmm6avtxd/image/upload/Robopanda-Education_zwx0bm.png',
    apple_touch_icon_url: 'https://res.cloudinary.com/dmm6avtxd/image/upload/Robopanda-Education_zwx0bm.png',
    og_image_url: 'https://res.cloudinary.com/dmm6avtxd/image/upload/Robopanda-Education_zwx0bm.png',
    watermark_url: 'https://res.cloudinary.com/dmm6avtxd/image/upload/Robopanda-Education_zwx0bm.png',
    logo_alt: 'Robopanda',
};

function readCache() {
    try {
        const raw = sessionStorage.getItem(CACHE_KEY);
        if (!raw) return null;
        const parsed = JSON.parse(raw);
        if (!parsed?.savedAt || Date.now() - parsed.savedAt > CACHE_TTL) return null;
        return parsed.data || null;
    } catch (error) {
        return null;
    }
}

function writeCache(data) {
    try {
        sessionStorage.setItem(CACHE_KEY, JSON.stringify({ savedAt: Date.now(), data }));
    } catch (error) {
        // storage penuh / diblokir — abaikan
    }
}

async function loadBranding() {
    const cached = readCache();
    if (cached) return cached;

    const { data, error } = await supabase
        .from('site_branding')
        .select('logo_url, logo_dark_url, favicon_url, apple_touch_icon_url, og_image_url, watermark_url, logo_alt')
        .eq('id', true)
        .maybeSingle();

    if (error) throw error;
    if (data) writeCache(data);
    return data || null;
}

function setLink(rel, href) {
    if (!href) return;
    let link = document.querySelector(`link[rel="${rel}"]`);
    if (!link) {
        link = document.createElement('link');
        link.rel = rel;
        document.head.appendChild(link);
    }
    link.href = href;

    const ext = String(href).split('?')[0].split('.').pop().toLowerCase();
    link.type = ext === 'svg' ? 'image/svg+xml' : ext === 'webp' ? 'image/webp' : 'image/png';
}

function setMeta(selector, content) {
    if (!content) return;
    let meta = document.querySelector(selector);
    if (!meta) return; // jangan buat meta baru agar tidak menduplikasi
    meta.setAttribute('content', content);
}

function setImages(selector, src, alt) {
    if (!src) return;
    document.querySelectorAll(selector).forEach(image => {
        image.src = src;
        if (alt) image.alt = alt;
    });
}

// Watermark dirender ulang oleh modul Explorer setelah branding dimuat,
// jadi pantau elemen baru agar logonya tetap memakai aset terbaru.
const brandState = { watermark: '' };
let watermarkObserver = null;

function applyWatermark(src) {
    if (!src) return;
    document.querySelectorAll('.modal-watermark').forEach(image => {
        if (image.src !== src) image.src = src;
    });
}

function ensureWatermarkObserver() {
    if (watermarkObserver || !document.body) return;
    watermarkObserver = new MutationObserver(() => applyWatermark(brandState.watermark));
    watermarkObserver.observe(document.body, { childList: true, subtree: true });
}

function apply(data) {
    const brand = { ...FALLBACK, ...(data || {}) };
    const alt = brand.logo_alt || FALLBACK.logo_alt;

    setLink('icon', brand.favicon_url);
    setLink('apple-touch-icon', brand.apple_touch_icon_url);
    setMeta('meta[property="og:image"]', brand.og_image_url);
    setMeta('meta[name="twitter:image"]', brand.og_image_url);

    setImages('img.main-logo', brand.logo_url, alt);
    setImages('.login-box-logo img', brand.logo_url, alt);
    setImages('header .brand img', brand.logo_url, alt);
    setImages('footer .footer-brand img', brand.logo_url, alt);

    brandState.watermark = brand.watermark_url || brand.logo_url;
    applyWatermark(brandState.watermark);
    ensureWatermarkObserver();
}

export async function applyBranding() {
    try {
        const data = await loadBranding();
        apply(data);
    } catch (error) {
        // Tabel belum ada / offline: biarkan aset statis di HTML.
        console.debug('[branding] aset dinamis tidak tersedia:', error?.message || error);
    }
}

applyBranding();
