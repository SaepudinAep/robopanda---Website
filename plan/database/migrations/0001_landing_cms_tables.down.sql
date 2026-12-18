-- =====================================================================
-- 0001_landing_cms_tables.down.sql
-- Rollback 0001. Jalankan SETELAH 0002.down (urutan terbalik).
-- =====================================================================

drop table if exists public.leads cascade;
drop table if exists public.landing_partners cascade;
drop table if exists public.landing_testimonials cascade;
drop table if exists public.landing_faqs cascade;
drop table if exists public.landing_programs cascade;
drop table if exists public.landing_settings cascade;

drop function if exists public.landing_set_updated_at();
drop function if exists public.landing_current_user_role();