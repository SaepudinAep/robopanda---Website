-- Add CMS-managed hero photos to an existing Landing CMS installation.
-- Apply once after landing-cms-all-in-one.sql has been reviewed and applied.
-- Test this migration in staging first; do not run it against Production without approval.

BEGIN;

DO $preflight$
BEGIN
  IF to_regclass('public.landing_hero_slides') IS NOT NULL THEN
    RAISE EXCEPTION
      'Hero slides migration stopped: public.landing_hero_slides already exists; inspect it before proceeding';
  END IF;

  IF to_regprocedure('landing_cms_private.landing_current_user_role()') IS NULL
     OR to_regprocedure('landing_cms_private.landing_set_updated_at()') IS NULL THEN
    RAISE EXCEPTION
      'Hero slides migration stopped: Landing CMS helper functions are missing';
  END IF;
END;
$preflight$;

CREATE TABLE public.landing_hero_slides (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  image_url    text NOT NULL
               CHECK (image_url ~ '^https://res[.]cloudinary[.]com/[^[:space:]]+$'),
  alt_text     text NOT NULL
               CHECK (length(btrim(alt_text)) BETWEEN 1 AND 250),
  caption      text
               CHECK (caption IS NULL OR length(btrim(caption)) <= 160),
  order_index  integer NOT NULL DEFAULT 0 CHECK (order_index >= 0),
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

CREATE INDEX idx_landing_hero_slides_public
  ON public.landing_hero_slides (is_published, consent_obtained, order_index);

CREATE TRIGGER trg_landing_hero_slides_updated
  BEFORE UPDATE ON public.landing_hero_slides
  FOR EACH ROW EXECUTE FUNCTION landing_cms_private.landing_set_updated_at();

ALTER TABLE public.landing_hero_slides ENABLE ROW LEVEL SECURITY;

CREATE POLICY landing_hero_slides_public_read
  ON public.landing_hero_slides FOR SELECT TO anon, authenticated
  USING (is_published IS TRUE AND consent_obtained IS TRUE);
CREATE POLICY landing_hero_slides_admin_manage
  ON public.landing_hero_slides FOR ALL TO authenticated
  USING ((SELECT landing_cms_private.landing_current_user_role()) = 'super_admin')
  WITH CHECK ((SELECT landing_cms_private.landing_current_user_role()) = 'super_admin');

REVOKE ALL ON TABLE public.landing_hero_slides
  FROM PUBLIC, anon, authenticated, service_role;

GRANT SELECT (id, image_url, alt_text, caption, order_index, is_published)
  ON public.landing_hero_slides TO anon;
GRANT SELECT, INSERT, UPDATE, DELETE
  ON public.landing_hero_slides TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION landing_cms_private.landing_set_updated_at()
  TO authenticated, service_role;

COMMIT;
