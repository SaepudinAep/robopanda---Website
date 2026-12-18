-- WARNING: this permanently removes all CMS hero-slide rows. Export the table first.
-- Cloudinary images are not deleted by this SQL; remove them separately only when safe.

BEGIN;
DROP TABLE IF EXISTS public.landing_hero_slides;
COMMIT;
