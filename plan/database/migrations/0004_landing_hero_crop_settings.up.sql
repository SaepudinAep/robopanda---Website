BEGIN;

ALTER TABLE public.landing_hero_slides
  ADD COLUMN IF NOT EXISTS crop_x smallint NOT NULL DEFAULT 50,
  ADD COLUMN IF NOT EXISTS crop_y smallint NOT NULL DEFAULT 50,
  ADD COLUMN IF NOT EXISTS crop_zoom smallint NOT NULL DEFAULT 100;

GRANT SELECT (crop_x, crop_y, crop_zoom)
  ON public.landing_hero_slides TO anon, authenticated;
GRANT INSERT (crop_x, crop_y, crop_zoom)
  ON public.landing_hero_slides TO authenticated;
GRANT UPDATE (crop_x, crop_y, crop_zoom)
  ON public.landing_hero_slides TO authenticated;

NOTIFY pgrst, 'reload schema';

COMMIT;
