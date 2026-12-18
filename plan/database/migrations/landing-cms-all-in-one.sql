-- =====================================================================
-- LANDING PAGE CMS — MIGRASI GABUNGAN (ALL-IN-ONE) — HARDENED v2
-- Tempel SEKALI di Supabase SQL Editor. Idempoten & 1 transaksi (atomic).
-- ---------------------------------------------------------------------
-- PERUBAHAN KEAMANAN v2:
--  (1) Guard user_profiles: INSERT dipaksa role=student (client) + UPDATE blok role.
--  (2) Helper RLS di schema privat app_private, search_path='', EXECUTE dibatasi.
--  (3) landing_settings.is_public default FALSE (publik hanya bila disengaja).
--  (4) GRANT eksplisit: anon (kolom publik) + authenticated (CRUD konten, leads).
--  (5) Policy admin dibatasi TO authenticated.
--  (6) leads_force_defaults hanya memaksa untuk client (service_role bebas).
-- ---------------------------------------------------------------------
-- CATATAN: perubahan role user HANYA lewat service_role (Edge Function/SQL Editor).
-- =====================================================================

begin;

-- (1) ===== PRASYARAT: cegah eskalasi role (INSERT + UPDATE) =====
create or replace function public.guard_user_profiles_role()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if coalesce(auth.role(), '') in ('authenticated', 'anon') then
    if tg_op = 'INSERT' then
      new.role := 'student';
    elsif tg_op = 'UPDATE' then
      if new.role is distinct from old.role then
        raise exception 'Perubahan kolom role hanya boleh lewat service_role (server-side).';
      end if;
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_guard_user_profiles_role on public.user_profiles;
create trigger trg_guard_user_profiles_role
  before insert or update on public.user_profiles
  for each row execute function public.guard_user_profiles_role();

-- (2) ===== SCHEMA PRIVAT + HELPER (search_path ketat) =====
create schema if not exists app_private;

create or replace function app_private.landing_current_user_role()
returns text language sql stable security definer set search_path = ''
as $$
  select role::text from public.user_profiles where id = auth.uid();
$$;

create or replace function app_private.landing_set_updated_at()
returns trigger language plpgsql set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

grant usage on schema app_private to anon, authenticated;
revoke execute on function app_private.landing_current_user_role() from public;
grant execute on function app_private.landing_current_user_role() to authenticated, service_role;
revoke execute on function app_private.landing_set_updated_at() from public;
grant execute on function app_private.landing_set_updated_at() to authenticated, service_role;
-- (3) ===== TABEL KONTEN PUBLIK + LEADS =====
create table if not exists public.landing_settings (
  id          uuid primary key default gen_random_uuid(),
  key         text not null unique,
  value       text,
  is_public   boolean not null default false,
  updated_at  timestamptz not null default now(),
  updated_by  uuid references auth.users(id)
);

create table if not exists public.landing_programs (
  id           uuid primary key default gen_random_uuid(),
  level_id     uuid references public.levels(id),
  name         text not null,
  age_range    text,
  description  text,
  highlights   text[] default '{}',
  emoji        text,
  order_index  integer not null default 0,
  is_published boolean not null default false,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  updated_by   uuid references auth.users(id),
  published_at timestamptz,
  published_by uuid references auth.users(id)
);

create table if not exists public.landing_faqs (
  id           uuid primary key default gen_random_uuid(),
  question     text not null,
  answer       text not null,
  order_index  integer not null default 0,
  is_published boolean not null default false,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  updated_by   uuid references auth.users(id),
  published_at timestamptz,
  published_by uuid references auth.users(id)
);

create table if not exists public.landing_testimonials (
  id                uuid primary key default gen_random_uuid(),
  quote             text not null,
  author_name       text not null,
  author_role       text,
  rating            integer check (rating between 1 and 5),
  avatar_url        text,
  is_minor          boolean not null default false,
  consent_obtained  boolean not null default false,
  order_index       integer not null default 0,
  is_published      boolean not null default false,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  updated_by        uuid references auth.users(id),
  published_at      timestamptz,
  published_by      uuid references auth.users(id)
);

create table if not exists public.landing_partners (
  id           uuid primary key default gen_random_uuid(),
  name         text not null,
  logo_url     text,
  website_url  text,
  order_index  integer not null default 0,
  is_published boolean not null default false,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

create table if not exists public.leads (
  id          uuid primary key default gen_random_uuid(),
  name        text not null,
  phone       text,
  email       text,
  message     text,
  source      text default 'landing',
  status      text not null default 'baru' check (status in ('baru','dihubungi','selesai','batal')),
  consent     boolean not null default false,
  user_agent  text,
  created_at  timestamptz not null default now(),
  handled_by  uuid references auth.users(id),
  handled_at  timestamptz
);

-- (4) ===== INDEX =====
create index if not exists idx_landing_programs_pub on public.landing_programs (is_published, order_index);
create index if not exists idx_landing_faqs_pub     on public.landing_faqs (is_published, order_index);
create index if not exists idx_landing_testi_pub    on public.landing_testimonials (is_published, order_index);
create index if not exists idx_landing_partners_pub on public.landing_partners (is_published, order_index);
create index if not exists idx_leads_status          on public.leads (status, created_at desc);
-- (5) ===== TRIGGER updated_at (via app_private) =====
drop trigger if exists trg_landing_settings_updated on public.landing_settings;
create trigger trg_landing_settings_updated before update on public.landing_settings
  for each row execute function app_private.landing_set_updated_at();
drop trigger if exists trg_landing_programs_updated on public.landing_programs;
create trigger trg_landing_programs_updated before update on public.landing_programs
  for each row execute function app_private.landing_set_updated_at();
drop trigger if exists trg_landing_faqs_updated on public.landing_faqs;
create trigger trg_landing_faqs_updated before update on public.landing_faqs
  for each row execute function app_private.landing_set_updated_at();
drop trigger if exists trg_landing_testi_updated on public.landing_testimonials;
create trigger trg_landing_testi_updated before update on public.landing_testimonials
  for each row execute function app_private.landing_set_updated_at();
drop trigger if exists trg_landing_partners_updated on public.landing_partners;
create trigger trg_landing_partners_updated before update on public.landing_partners
  for each row execute function app_private.landing_set_updated_at();

-- (5b) ===== TRIGGER leads: paksa nilai server-controlled (client saja) =====
create or replace function public.leads_force_defaults()
returns trigger language plpgsql set search_path = '' as $$
begin
  if coalesce(auth.role(), '') in ('authenticated', 'anon') then
    new.status := 'baru';
    new.handled_by := null;
    new.handled_at := null;
  end if;
  if new.created_at is null then new.created_at := now(); end if;
  if new.source   is null then new.source := 'landing'; end if;
  return new;
end;
$$;

drop trigger if exists trg_leads_force_defaults on public.leads;
create trigger trg_leads_force_defaults before insert on public.leads
  for each row execute function public.leads_force_defaults();

-- (6) ===== RLS ENABLE =====
alter table public.landing_settings     enable row level security;
alter table public.landing_programs     enable row level security;
alter table public.landing_faqs         enable row level security;
alter table public.landing_testimonials enable row level security;
alter table public.landing_partners     enable row level security;
alter table public.leads                enable row level security;

-- (7) ===== POLICY: baca publik (published) — anon & authenticated =====
drop policy if exists program_baca_published on public.landing_programs;
create policy program_baca_published on public.landing_programs for select to anon, authenticated using (is_published = true);
drop policy if exists faq_baca_published on public.landing_faqs;
create policy faq_baca_published on public.landing_faqs for select to anon, authenticated using (is_published = true);
drop policy if exists testimoni_baca_published on public.landing_testimonials;
create policy testimoni_baca_published on public.landing_testimonials for select to anon, authenticated using (is_published = true and consent_obtained = true);
drop policy if exists mitra_baca_published on public.landing_partners;
create policy mitra_baca_published on public.landing_partners for select to anon, authenticated using (is_published = true);
drop policy if exists pengaturan_baca_publik on public.landing_settings;
create policy pengaturan_baca_publik on public.landing_settings for select to anon, authenticated using (is_public = true);

-- (7b) ===== POLICY: super_admin kelola penuh — TO authenticated =====
drop policy if exists program_kelola_admin on public.landing_programs;
create policy program_kelola_admin on public.landing_programs for all to authenticated using (app_private.landing_current_user_role() = 'super_admin') with check (app_private.landing_current_user_role() = 'super_admin');
drop policy if exists faq_kelola_admin on public.landing_faqs;
create policy faq_kelola_admin on public.landing_faqs for all to authenticated using (app_private.landing_current_user_role() = 'super_admin') with check (app_private.landing_current_user_role() = 'super_admin');
drop policy if exists testimoni_kelola_admin on public.landing_testimonials;
create policy testimoni_kelola_admin on public.landing_testimonials for all to authenticated using (app_private.landing_current_user_role() = 'super_admin') with check (app_private.landing_current_user_role() = 'super_admin');
drop policy if exists mitra_kelola_admin on public.landing_partners;
create policy mitra_kelola_admin on public.landing_partners for all to authenticated using (app_private.landing_current_user_role() = 'super_admin') with check (app_private.landing_current_user_role() = 'super_admin');
drop policy if exists pengaturan_kelola_admin on public.landing_settings;
create policy pengaturan_kelola_admin on public.landing_settings for all to authenticated using (app_private.landing_current_user_role() = 'super_admin') with check (app_private.landing_current_user_role() = 'super_admin');

-- (7c) ===== POLICY: leads =====
drop policy if exists publik_kirim_lead on public.leads;
create policy publik_kirim_lead on public.leads for insert to anon, authenticated with check (consent = true);
drop policy if exists staf_baca_lead on public.leads;
create policy staf_baca_lead on public.leads for select to authenticated using (app_private.landing_current_user_role() in ('super_admin','pic'));
drop policy if exists staf_update_lead on public.leads;
create policy staf_update_lead on public.leads for update to authenticated using (app_private.landing_current_user_role() in ('super_admin','pic')) with check (app_private.landing_current_user_role() in ('super_admin','pic'));
-- (8) ===== GRANT MINIMUM EKSPLISIT =====
-- anon (publik): hanya baca KOLOM publik tabel konten (RLS batasi baris)
revoke all on public.landing_programs, public.landing_faqs, public.landing_testimonials, public.landing_partners, public.landing_settings from anon;
grant select (id, level_id, name, age_range, description, highlights, emoji, order_index) on public.landing_programs to anon;
grant select (id, question, answer, order_index) on public.landing_faqs to anon;
grant select (id, quote, author_name, author_role, rating, avatar_url) on public.landing_testimonials to anon;
grant select (id, name, logo_url, website_url, order_index) on public.landing_partners to anon;
grant select (key, value) on public.landing_settings to anon;

-- anon: leads hanya INSERT kolom aman
revoke all on public.leads from anon;
grant insert (name, phone, email, message, source, consent) on public.leads to anon;

-- authenticated (staf/admin): CRUD konten (RLS + policy super_admin yang membatasi) + leads
-- Catatan: authenticated membaca kolom internal (updated_by/published_by);
-- untuk menyembunyikannya dari pengguna login non-admin, pakai view + service_role (lihat catatan).
grant select, insert, update, delete on public.landing_programs, public.landing_faqs, public.landing_testimonials, public.landing_partners, public.landing_settings to authenticated;
grant insert, select, update on public.leads to authenticated;

commit;