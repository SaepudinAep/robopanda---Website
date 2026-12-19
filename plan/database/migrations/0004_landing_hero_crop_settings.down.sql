-- WARNING: This removes saved crop settings from all hero slides.
BEGIN;

ALTER TABLE public.landing_hero_slides
  DROP COLUMN IF EXISTS crop_zoom,
  DROP COLUMN IF EXISTS crop_y,
  DROP COLUMN IF EXISTS crop_x;

COMMIT;
