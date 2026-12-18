-- =====================================================================
-- LANDING PAGE CMS — MIGRASI GABUNGAN (ALL-IN-ONE)
-- Tempel SEKALI di Supabase -> SQL Editor -> Run.
-- Idempoten (aman diulang) & dibungkus 1 transaksi (atomic).
-- Status: USULAN. Uji di project non-production dulu.
-- Prasyarat: tabel public.levels & public.user_profiles sudah ada.
-- =====================================================================

begin;

-- 1) HELPER FUNCTION (ber-namespace landing_*)
create or replace function public.landing_current_user_role()
returns text language sql stable security definer set search_path = public
as $$
  select role::text from public.user_profiles where id = auth.uid();
$$;

create or replace function public.landing_set_updated_at()
returns trigger language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- 2) TABEL KONTEN PUBLIK + LEADS
create table if not exists public.landing_settings (
  id          uuid primary key default gen_random_uuid(),
  key         text not null unique,
  value       text,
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
-- 3) INDEX
create index if not exists idx_landing_programs_pub on public.landing_programs (is_published, order_index);
create index if not exists idx_landing_faqs_pub     on public.landing_faqs (is_published, order_index);
create index if not exists idx_landing_testi_pub    on public.landing_testimonials (is_published, order_index);
create index if not exists idx_landing_partners_pub on public.landing_partners (is_published, order_index);
create index if not exists idx_leads_status          on public.leads (status, created_at desc);

-- 4) TRIGGER auto-update updated_at
drop trigger if exists trg_landing_settings_updated on public.landing_settings;
create trigger trg_landing_settings_updated before update on public.landing_settings
  for each row execute function public.landing_set_updated_at();
drop trigger if exists trg_landing_programs_updated on public.landing_programs;
create trigger trg_landing_programs_updated before update on public.landing_programs
  for each row execute function public.landing_set_updated_at();
drop trigger if exists trg_landing_faqs_updated on public.landing_faqs;
create trigger trg_landing_faqs_updated before update on public.landing_faqs
  for each row execute function public.landing_set_updated_at();
drop trigger if exists trg_landing_testi_updated on public.landing_testimonials;
create trigger trg_landing_testi_updated before update on public.landing_testimonials
  for each row execute function public.landing_set_updated_at();
drop trigger if exists trg_landing_partners_updated on public.landing_partners;
create trigger trg_landing_partners_updated before update on public.landing_partners
  for each row execute function public.landing_set_updated_at();

-- 5) RLS + SELURUH POLICY
alter table public.landing_settings     enable row level security;
alter table public.landing_programs     enable row level security;
alter table public.landing_faqs         enable row level security;
alter table public.landing_testimonials enable row level security;
alter table public.landing_partners     enable row level security;
alter table public.leads                enable row level security;
-- KONTEN PUBLIK: baca published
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

-- SUPER ADMIN: kelola penuh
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

-- LEADS: publik insert (wajib consent), staf baca/ubah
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

commit;