-- ============================================================================
-- Categories: "ICE", "Aice Ice Cream", "General Tindahan"
-- (the old "Ice Cream Container" is renamed to "ICE")
-- Run in Supabase Dashboard -> SQL Editor. Safe to re-run.
-- ============================================================================

ALTER TABLE public.products    DROP CONSTRAINT IF EXISTS products_category_check;
ALTER TABLE public.daily_sales DROP CONSTRAINT IF EXISTS daily_sales_category_check;

UPDATE public.products    SET category = 'ICE' WHERE category = 'Ice Cream Container';
UPDATE public.daily_sales SET category = 'ICE' WHERE category = 'Ice Cream Container';

ALTER TABLE public.products
  ALTER COLUMN category SET DEFAULT 'General Tindahan',
  ADD CONSTRAINT products_category_check
    CHECK (category IN ('ICE', 'Aice Ice Cream', 'General Tindahan'));

ALTER TABLE public.daily_sales
  ADD CONSTRAINT daily_sales_category_check
    CHECK (category IN ('ICE', 'Aice Ice Cream', 'General Tindahan'));
