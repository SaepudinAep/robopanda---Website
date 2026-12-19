-- Robopanda Landing CMS — one-time Supabase SQL Editor script
-- Status: proposed; review and test in a non-production project first.
--
-- Run this file only when none of the CMS tables/functions below already exist.
-- It is transactional: any error aborts the whole migration.
-- Do not combine it with the older 0001/0002 split migration files.
-- Keep landing_cms_private out of Supabase's Data API exposed schemas.
--
-- This migration does not change grants, policies, or triggers on user_profiles.
-- Admin user and role management must continue using its existing access rules.

BEGIN;

DO $preflight$
BEGIN
  IF to_regclass('public.levels') IS NULL
     OR to_regclass('public.user_profiles') IS NULL THEN
    RAISE EXCEPTION
      'CMS migration stopped: public.levels and public.user_profiles must exist';
  END IF;

  IF NOT EXISTS (
       SELECT 1 FROM information_schema.columns
       WHERE table_schema = 'public' AND table_name = 'levels'
         AND column_name = 'id' AND data_type = 'uuid'
     )
     OR NOT EXISTS (
       SELECT 1 FROM information_schema.columns
       WHERE table_schema = 'public' AND table_name = 'user_profiles'
         AND column_name = 'id' AND data_type = 'uuid'
     )
     OR NOT EXISTS (
       SELECT 1 FROM information_schema.columns
       WHERE table_schema = 'public' AND table_name = 'user_profiles' AND column_name = 'role'
     )
     OR NOT EXISTS (
       SELECT 1 FROM information_schema.columns
       WHERE table_schema = 'public' AND table_name = 'user_profiles'
         AND column_name = 'is_active' AND data_type = 'boolean'
     ) THEN
    RAISE EXCEPTION
      'CMS migration stopped: expected UUID ids, role, and boolean is_active columns are missing';
  END IF;

  IF to_regclass('public.landing_settings') IS NOT NULL
     OR to_regclass('public.landing_programs') IS NOT NULL
     OR to_regclass('public.landing_faqs') IS NOT NULL
     OR to_regclass('public.landing_testimonials') IS NOT NULL
     OR to_regclass('public.landing_partners') IS NOT NULL
     OR to_regclass('public.landing_hero_slides') IS NOT NULL
     OR to_regclass('public.leads') IS NOT NULL
     OR EXISTS (
       SELECT 1 FROM pg_namespace WHERE nspname = 'landing_cms_private'
     ) THEN
    RAISE EXCEPTION
      'CMS migration stopped: CMS objects already exist; inspect the database instead of rerunning or mixing migrations';
  END IF;

  IF to_regprocedure('public.landing_current_user_role()') IS NOT NULL
     OR to_regprocedure('public.landing_set_updated_at()') IS NOT NULL
     OR to_regprocedure('public.leads_force_defaults()') IS NOT NULL
     OR to_regprocedure('public.guard_user_profiles_role()') IS NOT NULL
     OR to_regprocedure('app_private.landing_current_user_role()') IS NOT NULL
     OR to_regprocedure('app_private.landing_set_updated_at()') IS NOT NULL THEN
    RAISE EXCEPTION
      'CMS migration stopped: legacy CMS helper functions exist; inspect before proceeding';
  END IF;
END;
$preflight$;

CREATE SCHEMA landing_cms_private;
REVOKE ALL ON SCHEMA landing_cms_private FROM PUBLIC, anon, authenticated, service_role;
GRANT USAGE ON SCHEMA landing_cms_private TO anon, authenticated, service_role;

CREATE FUNCTION landing_cms_private.landing_current_user_role()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT up.role::text
  FROM public.user_profiles AS up
  WHERE up.id = auth.uid()
    AND up.is_active IS TRUE;
$function$;

CREATE FUNCTION landing_cms_private.landing_set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $function$
BEGIN
  NEW.updated_at := pg_catalog.now();
  RETURN NEW;
END;
$function$;

CREATE FUNCTION landing_cms_private.leads_force_defaults()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $function$
BEGIN
  IF auth.role() IN ('anon', 'authenticated') THEN
    NEW.source := 'landing';
    NEW.status := 'baru';
    NEW.handled_by := NULL;
    NEW.handled_at := NULL;
    NEW.created_at := pg_catalog.now();
  END IF;
  RETURN NEW;
END;
$function$;

CREATE TABLE public.landing_settings (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  key         text NOT NULL UNIQUE,
  value       text,
  is_public   boolean NOT NULL DEFAULT false,
  updated_at  timestamptz NOT NULL DEFAULT now(),
  updated_by  uuid REFERENCES auth.users(id)
);

CREATE TABLE public.landing_programs (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  level_id     uuid REFERENCES public.levels(id),
  name         text NOT NULL,
  age_range    text,
  description  text,
  highlights   text[] NOT NULL DEFAULT '{}',
  emoji        text,
  order_index  integer NOT NULL DEFAULT 0,
  is_published boolean NOT NULL DEFAULT false,
  created_at   timestamptz NOT NULL DEFAULT now(),
  updated_at   timestamptz NOT NULL DEFAULT now(),
  updated_by   uuid REFERENCES auth.users(id),
  published_at timestamptz,
  published_by uuid REFERENCES auth.users(id)
);

CREATE TABLE public.landing_faqs (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  question     text NOT NULL,
  answer       text NOT NULL,
  order_index  integer NOT NULL DEFAULT 0,
  is_published boolean NOT NULL DEFAULT false,
  created_at   timestamptz NOT NULL DEFAULT now(),
  updated_at   timestamptz NOT NULL DEFAULT now(),
  updated_by   uuid REFERENCES auth.users(id),
  published_at timestamptz,
  published_by uuid REFERENCES auth.users(id)
);

CREATE TABLE public.landing_testimonials (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  quote             text NOT NULL,
  author_name       text NOT NULL,
  author_role       text,
  rating            integer CHECK (rating BETWEEN 1 AND 5),
  avatar_url        text,
  is_minor          boolean NOT NULL DEFAULT false,
  consent_obtained  boolean NOT NULL DEFAULT false,
  order_index       integer NOT NULL DEFAULT 0,
  is_published      boolean NOT NULL DEFAULT false,
  created_at        timestamptz NOT NULL DEFAULT now(),
  updated_at        timestamptz NOT NULL DEFAULT now(),
  updated_by        uuid REFERENCES auth.users(id),
  published_at      timestamptz,
  published_by      uuid REFERENCES auth.users(id),
  CONSTRAINT landing_testimonials_publish_requires_consent
    CHECK (NOT is_published OR consent_obtained)
);

CREATE TABLE public.landing_partners (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name         text NOT NULL,
  logo_url     text,
  website_url  text,
  order_index  integer NOT NULL DEFAULT 0,
  is_published boolean NOT NULL DEFAULT false,
  created_at   timestamptz NOT NULL DEFAULT now(),
  updated_at   timestamptz NOT NULL DEFAULT now(),
  updated_by   uuid REFERENCES auth.users(id),
  published_at timestamptz,
  published_by uuid REFERENCES auth.users(id)
);

CREATE TABLE public.landing_hero_slides (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  image_url    text NOT NULL
               CHECK (image_url ~ '^https://res[.]cloudinary[.]com/[^[:space:]]+$'),
  alt_text     text NOT NULL
               CHECK (length(btrim(alt_text)) BETWEEN 1 AND 250),
  caption      text
               CHECK (caption IS NULL OR length(btrim(caption)) <= 160),
  order_index  integer NOT NULL DEFAULT 0 CHECK (order_index >= 0),
  crop_x       smallint NOT NULL DEFAULT 50,
  crop_y       smallint NOT NULL DEFAULT 50,
  crop_zoom    smallint NOT NULL DEFAULT 100,
  consent_obtained boolean NOT NULL DEFAULT false,
  is_published boolean NOT NULL DEFAULT false,
  created_at   timestamptz NOT NULL DEFAULT now(),
  updated_at   timestamptz NOT NULL DEFAULT now(),
  updated_by   uuid REFERENCES auth.users(id),
  published_at timestamptz,
  published_by uuid REFERENCES auth.users(id),
  CONSTRAINT landing_hero_slides_publish_requires_consent
    CHECK (NOT is_published OR consent_obtained)
);

CREATE TABLE public.leads (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name        text NOT NULL CHECK (length(btrim(name)) BETWEEN 1 AND 160),
  phone       text,
  email       text,
  message     text,
  source      text NOT NULL DEFAULT 'landing',
  status      text NOT NULL DEFAULT 'baru'
              CHECK (status IN ('baru', 'dihubungi', 'selesai', 'batal')),
  consent     boolean NOT NULL DEFAULT false,
  created_at  timestamptz NOT NULL DEFAULT now(),
  handled_by  uuid REFERENCES auth.users(id),
  handled_at  timestamptz
);

CREATE INDEX idx_landing_programs_public
  ON public.landing_programs (is_published, order_index);
CREATE INDEX idx_landing_faqs_public
  ON public.landing_faqs (is_published, order_index);
CREATE INDEX idx_landing_testimonials_public
  ON public.landing_testimonials (is_published, consent_obtained, order_index);
CREATE INDEX idx_landing_partners_public
  ON public.landing_partners (is_published, order_index);
CREATE INDEX idx_landing_hero_slides_public
  ON public.landing_hero_slides (is_published, consent_obtained, order_index);
CREATE INDEX idx_landing_leads_status_created
  ON public.leads (status, created_at DESC);

CREATE TRIGGER trg_landing_settings_updated
  BEFORE UPDATE ON public.landing_settings
  FOR EACH ROW EXECUTE FUNCTION landing_cms_private.landing_set_updated_at();
CREATE TRIGGER trg_landing_programs_updated
  BEFORE UPDATE ON public.landing_programs
  FOR EACH ROW EXECUTE FUNCTION landing_cms_private.landing_set_updated_at();
CREATE TRIGGER trg_landing_faqs_updated
  BEFORE UPDATE ON public.landing_faqs
  FOR EACH ROW EXECUTE FUNCTION landing_cms_private.landing_set_updated_at();
CREATE TRIGGER trg_landing_testimonials_updated
  BEFORE UPDATE ON public.landing_testimonials
  FOR EACH ROW EXECUTE FUNCTION landing_cms_private.landing_set_updated_at();
CREATE TRIGGER trg_landing_partners_updated
  BEFORE UPDATE ON public.landing_partners
  FOR EACH ROW EXECUTE FUNCTION landing_cms_private.landing_set_updated_at();
CREATE TRIGGER trg_landing_hero_slides_updated
  BEFORE UPDATE ON public.landing_hero_slides
  FOR EACH ROW EXECUTE FUNCTION landing_cms_private.landing_set_updated_at();
CREATE TRIGGER trg_landing_leads_defaults
  BEFORE INSERT ON public.leads
  FOR EACH ROW EXECUTE FUNCTION landing_cms_private.leads_force_defaults();

ALTER TABLE public.landing_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.landing_programs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.landing_faqs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.landing_testimonials ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.landing_partners ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.landing_hero_slides ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.leads ENABLE ROW LEVEL SECURITY;

CREATE POLICY landing_settings_public_read
  ON public.landing_settings FOR SELECT TO anon, authenticated
  USING (is_public IS TRUE);
CREATE POLICY landing_settings_admin_manage
  ON public.landing_settings FOR ALL TO authenticated
  USING ((SELECT landing_cms_private.landing_current_user_role()) = 'super_admin')
  WITH CHECK ((SELECT landing_cms_private.landing_current_user_role()) = 'super_admin');

CREATE POLICY landing_programs_public_read
  ON public.landing_programs FOR SELECT TO anon, authenticated
  USING (is_published IS TRUE);
CREATE POLICY landing_programs_admin_manage
  ON public.landing_programs FOR ALL TO authenticated
  USING ((SELECT landing_cms_private.landing_current_user_role()) = 'super_admin')
  WITH CHECK ((SELECT landing_cms_private.landing_current_user_role()) = 'super_admin');

CREATE POLICY landing_faqs_public_read
  ON public.landing_faqs FOR SELECT TO anon, authenticated
  USING (is_published IS TRUE);
CREATE POLICY landing_faqs_admin_manage
  ON public.landing_faqs FOR ALL TO authenticated
  USING ((SELECT landing_cms_private.landing_current_user_role()) = 'super_admin')
  WITH CHECK ((SELECT landing_cms_private.landing_current_user_role()) = 'super_admin');

CREATE POLICY landing_testimonials_public_read
  ON public.landing_testimonials FOR SELECT TO anon, authenticated
  USING (is_published IS TRUE AND consent_obtained IS TRUE);
CREATE POLICY landing_testimonials_admin_manage
  ON public.landing_testimonials FOR ALL TO authenticated
  USING ((SELECT landing_cms_private.landing_current_user_role()) = 'super_admin')
  WITH CHECK ((SELECT landing_cms_private.landing_current_user_role()) = 'super_admin');

CREATE POLICY landing_partners_public_read
  ON public.landing_partners FOR SELECT TO anon, authenticated
  USING (is_published IS TRUE);
CREATE POLICY landing_partners_admin_manage
  ON public.landing_partners FOR ALL TO authenticated
  USING ((SELECT landing_cms_private.landing_current_user_role()) = 'super_admin')
  WITH CHECK ((SELECT landing_cms_private.landing_current_user_role()) = 'super_admin');

CREATE POLICY landing_hero_slides_public_read
  ON public.landing_hero_slides FOR SELECT TO anon, authenticated
  USING (is_published IS TRUE AND consent_obtained IS TRUE);
CREATE POLICY landing_hero_slides_admin_manage
  ON public.landing_hero_slides FOR ALL TO authenticated
  USING ((SELECT landing_cms_private.landing_current_user_role()) = 'super_admin')
  WITH CHECK ((SELECT landing_cms_private.landing_current_user_role()) = 'super_admin');

CREATE POLICY leads_public_insert
  ON public.leads FOR INSERT TO anon, authenticated
  WITH CHECK (consent IS TRUE);
CREATE POLICY leads_staff_read
  ON public.leads FOR SELECT TO authenticated
  USING ((SELECT landing_cms_private.landing_current_user_role()) IN ('super_admin', 'pic'));
CREATE POLICY leads_staff_update
  ON public.leads FOR UPDATE TO authenticated
  USING ((SELECT landing_cms_private.landing_current_user_role()) IN ('super_admin', 'pic'))
  WITH CHECK ((SELECT landing_cms_private.landing_current_user_role()) IN ('super_admin', 'pic'));

REVOKE ALL ON TABLE
  public.landing_settings,
  public.landing_programs,
  public.landing_faqs,
  public.landing_testimonials,
  public.landing_partners,
  public.landing_hero_slides,
  public.leads
FROM PUBLIC, anon, authenticated, service_role;

GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;

GRANT SELECT (key, value, is_public) ON public.landing_settings TO anon;
GRANT SELECT (id, level_id, name, age_range, description, highlights, emoji, order_index, is_published)
  ON public.landing_programs TO anon;
GRANT SELECT (id, question, answer, order_index, is_published)
  ON public.landing_faqs TO anon;
GRANT SELECT (id, quote, author_name, author_role, rating, avatar_url,
              order_index, is_published)
  ON public.landing_testimonials TO anon;
GRANT SELECT (id, name, logo_url, website_url, order_index, is_published)
  ON public.landing_partners TO anon;
GRANT SELECT (id, image_url, alt_text, caption, order_index, crop_x, crop_y, crop_zoom, is_published)
  ON public.landing_hero_slides TO anon;
GRANT INSERT (name, phone, email, message, source, consent)
  ON public.leads TO anon, authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON
  public.landing_settings,
  public.landing_programs,
  public.landing_faqs,
  public.landing_testimonials,
  public.landing_partners,
  public.landing_hero_slides
TO authenticated;
GRANT SELECT ON public.leads TO authenticated;
GRANT UPDATE (status, handled_by, handled_at) ON public.leads TO authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON
  public.landing_settings,
  public.landing_programs,
  public.landing_faqs,
  public.landing_testimonials,
  public.landing_partners,
  public.landing_hero_slides,
  public.leads
TO service_role;

REVOKE ALL ON FUNCTION landing_cms_private.landing_current_user_role()
  FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION landing_cms_private.landing_current_user_role()
  TO authenticated;
REVOKE ALL ON FUNCTION landing_cms_private.landing_set_updated_at()
  FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION landing_cms_private.landing_set_updated_at()
  TO authenticated, service_role;
REVOKE ALL ON FUNCTION landing_cms_private.leads_force_defaults()
  FROM PUBLIC, authenticated, service_role;
GRANT EXECUTE ON FUNCTION landing_cms_private.leads_force_defaults()
  TO anon, authenticated, service_role;

COMMIT;
