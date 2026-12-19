import { getHeroSlides } from './cms.js';

const ROTATION_INTERVAL = 6000;

const heroArt = document.getElementById('hero-art');
if (heroArt) {
    initializeHeroCarousel().catch((error) => {
        console.error('[hero-carousel] gagal memuat slideshow:', error);
    });
}

async function initializeHeroCarousel() {
    const slides = await getHeroSlides();
    if (!slides.length) return;

    const root = document.createElement('section');
    root.className = 'hero-carousel';
    root.setAttribute('role', 'region');
    root.setAttribute('aria-label', 'Foto kegiatan Robopanda');
    root.setAttribute('aria-roledescription', 'carousel');

    const slideElements = slides.map((slide, index) => {
        const figure = document.createElement('figure');
        figure.className = 'hero-carousel__slide';
        figure.setAttribute('role', 'group');
        figure.setAttribute('aria-roledescription', 'slide');
        figure.setAttribute('aria-label', `Foto ${index + 1} dari ${slides.length}`);
        figure.setAttribute('aria-hidden', 'true');
        figure.inert = true;

        const image = document.createElement('img');
        image.src = optimizedImageUrl(slide.image_url);
        image.alt = slide.alt_text;
        const cropX = cropValue(slide.crop_x, 50, 0, 100);
        const cropY = cropValue(slide.crop_y, 50, 0, 100);
        const cropZoom = cropValue(slide.crop_zoom, 100, 100, 250);
        image.style.objectPosition = `${cropX}% ${cropY}%`;
        image.style.transformOrigin = `${cropX}% ${cropY}%`;
        image.style.transform = `scale(${cropZoom / 100})`;
        image.loading = index === 0 ? 'eager' : 'lazy';
        image.decoding = 'async';
        figure.appendChild(image);

        if (slide.caption) {
            const caption = document.createElement('figcaption');
            caption.textContent = slide.caption;
            figure.appendChild(caption);
        }

        root.appendChild(figure);
        return figure;
    });

    if (slides.length > 1) {
        root.appendChild(createControls(slides, slideElements));
    }

    heroArt.replaceChildren(root);
    heroArt.classList.add('is-carousel');
    heroArt.removeAttribute('role');
    heroArt.removeAttribute('aria-label');
}

function optimizedImageUrl(url) {
    return url.replace('/upload/', '/upload/f_auto,q_auto,w_1600,c_limit/');
}

function cropValue(value, fallback, min, max) {
    const number = Number(value);
    if (value == null || !Number.isFinite(number)) return fallback;
    return Math.min(max, Math.max(min, number));
}

function createControls(slides, slideElements) {
    const controls = document.createElement('div');
    controls.className = 'hero-carousel__controls';

    const previous = createControl('←', 'Foto sebelumnya');
    const next = createControl('→', 'Foto berikutnya');

    const centerGroup = document.createElement('div');
    centerGroup.className = 'hero-carousel__group';
    const dots = document.createElement('div');
    dots.className = 'hero-carousel__dots';
    dots.setAttribute('aria-label', 'Pilih foto');

    let activeIndex = 0;
    let manualPlayback = null;
    let timer = null;
    let pointerInside = false;
    let focusInside = false;
    const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');

    const playPause = createControl('', '');
    const liveStatus = document.createElement('span');
    liveStatus.className = 'hero-carousel__status';
    liveStatus.setAttribute('role', 'status');
    liveStatus.setAttribute('aria-live', 'polite');
    liveStatus.setAttribute('aria-atomic', 'true');

    function wantsAutoPlay() {
        if (manualPlayback === 'play') return true;
        if (manualPlayback === 'pause') return false;
        return !reducedMotion.matches;
    }

    function updatePlayPause() {
        const isEnabled = wantsAutoPlay();
        playPause.textContent = isEnabled ? 'Ⅱ' : '▶';
        playPause.setAttribute('aria-label', isEnabled ? 'Jeda slideshow' : 'Mulai slideshow');
        playPause.title = isEnabled ? 'Jeda slideshow' : 'Mulai slideshow';
    }

    function updateSlides(announce = false) {
        slideElements.forEach((slide, index) => {
            const isActive = index === activeIndex;
            slide.classList.toggle('is-active', isActive);
            slide.setAttribute('aria-hidden', String(!isActive));
            slide.inert = !isActive;
            dots.children[index].setAttribute('aria-current', String(isActive));
        });
        if (announce) liveStatus.textContent = `Foto ${activeIndex + 1} dari ${slides.length}`;
    }

    function stopTimer() {
        if (timer !== null) {
            window.clearInterval(timer);
            timer = null;
        }
    }

    function syncTimer() {
        stopTimer();
        const temporarilyPaused = (pointerInside || focusInside) && manualPlayback !== 'play';
        if (!wantsAutoPlay() || temporarilyPaused || document.hidden) return;
        timer = window.setInterval(() => {
            activeIndex = (activeIndex + 1) % slides.length;
            updateSlides();
        }, ROTATION_INTERVAL);
    }

    function selectSlide(index, announce = true) {
        activeIndex = (index + slides.length) % slides.length;
        manualPlayback = 'pause';
        updateSlides(announce);
        updatePlayPause();
        syncTimer();
    }

    slides.forEach((slide, index) => {
        const dot = createControl(' ', `Tampilkan foto ${index + 1}`);
        dot.className = 'hero-carousel__dot';
        dot.addEventListener('click', () => selectSlide(index));
        dots.appendChild(dot);
    });

    previous.addEventListener('click', () => selectSlide(activeIndex - 1));
    next.addEventListener('click', () => selectSlide(activeIndex + 1));
    playPause.addEventListener('click', () => {
        manualPlayback = wantsAutoPlay() ? 'pause' : 'play';
        updatePlayPause();
        syncTimer();
    });

    centerGroup.append(dots, playPause);
    controls.append(previous, centerGroup, next, liveStatus);

    const carousel = slideElements[0].parentElement;
    carousel.appendChild(controls);
    carousel.addEventListener('pointerenter', () => {
        pointerInside = true;
        syncTimer();
    });
    carousel.addEventListener('pointerleave', () => {
        pointerInside = false;
        syncTimer();
    });
    carousel.addEventListener('focusin', () => {
        focusInside = true;
        if (wantsAutoPlay()) manualPlayback = 'pause';
        updatePlayPause();
        syncTimer();
    });
    carousel.addEventListener('focusout', (event) => {
        if (!carousel.contains(event.relatedTarget)) {
            focusInside = false;
            syncTimer();
        }
    });
    carousel.addEventListener('keydown', (event) => {
        if (event.altKey || event.ctrlKey || event.metaKey) return;
        if (event.key === 'ArrowLeft') {
            event.preventDefault();
            selectSlide(activeIndex - 1);
        } else if (event.key === 'ArrowRight') {
            event.preventDefault();
            selectSlide(activeIndex + 1);
        }
    });
    document.addEventListener('visibilitychange', syncTimer);
    reducedMotion.addEventListener?.('change', syncTimer);

    updateSlides();
    updatePlayPause();
    syncTimer();
    return controls;
}

function createControl(text, label) {
    const button = document.createElement('button');
    button.type = 'button';
    button.className = 'hero-carousel__control';
    button.textContent = text;
    button.setAttribute('aria-label', label);
    if (label) button.title = label;
    return button;
}
