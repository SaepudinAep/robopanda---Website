import { getPartners } from './cms.js';

function safeUrl(value) {
    try {
        const url = new URL(value);
        return url.protocol === 'https:' || url.protocol === 'http:' ? url.href : null;
    } catch {
        return null;
    }
}

async function initPartners() {
    const section = document.getElementById('partner');
    const grid = document.getElementById('partners-grid');
    if (!section || !grid) return;

    const partners = await getPartners();
    if (!Array.isArray(partners) || partners.length === 0) return;

    grid.replaceChildren();
    partners.forEach(partner => {
        const href = partner.website_url ? safeUrl(partner.website_url) : null;
        const card = document.createElement(href ? 'a' : 'div');
        card.className = 'partner-card';
        if (href) {
            card.href = href;
            card.target = '_blank';
            card.rel = 'noopener noreferrer';
            card.setAttribute('aria-label', partner.name || 'Partner');
        }

        if (partner.logo_url) {
            const img = document.createElement('img');
            img.className = 'partner-logo';
            img.src = partner.logo_url;
            img.alt = partner.name || 'Partner';
            img.loading = 'lazy';
            card.appendChild(img);
        }

        if (partner.name) {
            const span = document.createElement('span');
            span.className = 'partner-name';
            span.textContent = partner.name;
            card.appendChild(span);
        }

        grid.appendChild(card);
    });

    section.hidden = false;
}

initPartners();
