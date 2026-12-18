-- =====================================================================
-- 0000_preflight_check.sql  (READ-ONLY — aman dijalankan kapan saja)
-- Cek prasyarat & konflik SEBELUM menjalankan 0001/0002.
-- Tidak mengubah apa pun. Jalankan di SQL Editor lalu baca hasilnya.
-- =====================================================================

-- 1) Apakah tabel CMS sudah ada? (idealnya KOSONG)
select 'objek' as tipe, tablename as nama, 'tabel CMS' as kategori
from pg_tables
where schemaname = 'public'
  and tablename in ('landing_settings','landing_programs','landing_faqs',
                    'landing_testimonials','landing_partners','landing_hero_slides','leads');

-- 2) Apakah fungsi ber-namespace sudah ada? (idealnya KOSONG)
select 'objek' as tipe, p.proname as nama, 'function' as kategori
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.proname in ('landing_current_user_role','landing_set_updated_at');

-- 3) Dependency wajib: public.levels & public.user_profiles
--    Harus mengembalikan 2 baris (levels, user_profiles).
select 'dependency' as tipe, tablename as nama
from pg_tables
where schemaname = 'public' and tablename in ('levels','user_profiles')
order by tablename;