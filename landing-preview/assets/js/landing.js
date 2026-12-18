const contactDialog = document.getElementById('contact-dialog');
const contactNumber = document.getElementById('contact-number');
const whatsappLink = document.getElementById('whatsapp-link');
const menuToggle = document.querySelector('.menu-toggle');
const primaryNav = document.getElementById('primary-nav');
const whatsappPhone = '6289660150887';

function openContactDialog() {
  const formattedPhone = `+${whatsappPhone.slice(0, 2)} ${whatsappPhone.slice(2, 5)}-${whatsappPhone.slice(5, 9)}-${whatsappPhone.slice(9)}`;
  contactNumber.textContent = formattedPhone;
  whatsappLink.href = `https://wa.me/${whatsappPhone}`;
  contactDialog.showModal();
}

document.querySelectorAll('[data-contact]').forEach((button) => {
  button.addEventListener('click', openContactDialog);
});

document.querySelector('[data-close-dialog]').addEventListener('click', () => {
  contactDialog.close();
});

contactDialog.addEventListener('click', (event) => {
  if (event.target === contactDialog) {
    contactDialog.close();
  }
});

menuToggle.addEventListener('click', () => {
  const isExpanded = menuToggle.getAttribute('aria-expanded') === 'true';
  menuToggle.setAttribute('aria-expanded', String(!isExpanded));
  menuToggle.querySelector('[aria-hidden]').textContent = isExpanded ? '☰' : '×';
  primaryNav.classList.toggle('is-open', !isExpanded);
});

primaryNav.querySelectorAll('a').forEach((link) => {
  link.addEventListener('click', () => {
    menuToggle.setAttribute('aria-expanded', 'false');
    menuToggle.querySelector('[aria-hidden]').textContent = '☰';
    primaryNav.classList.remove('is-open');
  });
});

document.addEventListener('keydown', (event) => {
  if (event.key === 'Escape' && primaryNav.classList.contains('is-open')) {
    menuToggle.setAttribute('aria-expanded', 'false');
    menuToggle.querySelector('[aria-hidden]').textContent = '☰';
    primaryNav.classList.remove('is-open');
    menuToggle.focus();
  }
});

document.getElementById('current-year').textContent = new Date().getFullYear();
