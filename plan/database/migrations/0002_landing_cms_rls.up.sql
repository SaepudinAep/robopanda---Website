-- =====================================================================
-- 0002_landing_cms_rls.up.sql
-- Aktifkan RLS + policy: publik baca published, tulis super_admin, leads insert-only.
-- Memakai function ber-namespace public.landing_current_user_role().
-- Idempoten: drop policy lama dulu agar aman dijalankan ulang.
-- =====================================================================

alter table public.landing_settings     enable row level security;
alter table public.landing_programs     enable row level security;
alter table public.landing_faqs         enable row level security;
alter table public.landing_testimonials enable row level security;
alter table public.landing_partners     enable row level security;
alter table public.leads                enable row level security;

-- ================= KONTEN PUBLIK: baca published =================
drop policy if exists program_baca_published on public.landing_programs;
create policy program_baca_published on public.landing_programs
  for select using (is_published = true);

drop policy if exists faq_baca_published on public.landing_faqs;
create policy faq_baca_published on public.landing_faqs
  for select using (is_published = true);

drop policy if exists testimoni_baca_published on public.landing_testimonials;
create policy testimoni_baca_published on public.landing_testimonials
  for select using (is_published = true and consent_obtained = true);

drop policy if exists mitra_baca_published on public.landing_partners;
create policy mitra_baca_published on public.landing_partners
  for select using (is_published = true);

drop policy if exists pengaturan_baca_publik on public.landing_settings;
create policy pengaturan_baca_publik on public.landing_settings
  for select using (true);

-- ================= SUPER ADMIN: kelola penuh (termasuk draft) =================
drop policy if exists program_kelola_admin on public.landing_programs;
create policy program_kelola_admin on public.landing_programs
  for all using (public.landing_current_user_role() = 'super_admin')
  with check (public.landing_current_user_role() = 'super_admin');

drop policy if exists faq_kelola_admin on public.landing_faqs;
create policy faq_kelola_admin on public.landing_faqs
  for all using (public.landing_current_user_role() = 'super_admin')
  with check (public.landing_current_user_role() = 'super_admin');

drop policy if exists testimoni_kelola_admin on public.landing_testimonials;
create policy testimoni_kelola_admin on public.landing_testimonials
  for all using (public.landing_current_user_role() = 'super_admin')
  with check (public.landing_current_user_role() = 'super_admin');

drop policy if exists mitra_kelola_admin on public.landing_partners;
create policy mitra_kelola_admin on public.landing_partners
  for all using (public.landing_current_user_role() = 'super_admin')
  with check (public.landing_current_user_role() = 'super_admin');

drop policy if exists pengaturan_kelola_admin on public.landing_settings;
create policy pengaturan_kelola_admin on public.landing_settings
  for all using (public.landing_current_user_role() = 'super_admin')
  with check (public.landing_current_user_role() = 'super_admin');

-- ================= LEADS: publik insert (wajib consent), staf baca/ubah =================
drop policy if exists publik_kirim_lead on public.leads;
create policy publik_kirim_lead on public.leads
  for insert with check (consent = true);

drop policy if exists staf_baca_lead on public.leads;
create policy staf_baca_lead on public.leads
  for select using (public.landing_current_user_role() in ('super_admin','pic'));

drop policy if exists staf_update_lead on public.leads;
create policy staf_update_lead on public.leads
  for update using (public.landing_current_user_role() in ('super_admin','pic'))
  with check (public.landing_current_user_role() in ('super_admin','pic'));