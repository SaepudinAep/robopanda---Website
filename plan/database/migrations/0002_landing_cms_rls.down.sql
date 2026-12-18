-- =====================================================================
-- 0002_landing_cms_rls.down.sql
-- Rollback 0002: drop semua policy lalu matikan RLS.
-- =====================================================================

drop policy if exists program_baca_published   on public.landing_programs;
drop policy if exists program_kelola_admin     on public.landing_programs;
drop policy if exists faq_baca_published       on public.landing_faqs;
drop policy if exists faq_kelola_admin         on public.landing_faqs;
drop policy if exists testimoni_baca_published on public.landing_testimonials;
drop policy if exists testimoni_kelola_admin   on public.landing_testimonials;
drop policy if exists mitra_baca_published     on public.landing_partners;
drop policy if exists mitra_kelola_admin       on public.landing_partners;
drop policy if exists pengaturan_baca_publik   on public.landing_settings;
drop policy if exists pengaturan_kelola_admin  on public.landing_settings;
drop policy if exists publik_kirim_lead        on public.leads;
drop policy if exists staf_baca_lead           on public.leads;
drop policy if exists staf_update_lead         on public.leads;

alter table public.landing_settings     disable row level security;
alter table public.landing_programs     disable row level security;
alter table public.landing_faqs         disable row level security;
alter table public.landing_testimonials disable row level security;
alter table public.landing_partners     disable row level security;
alter table public.leads                disable row level security;