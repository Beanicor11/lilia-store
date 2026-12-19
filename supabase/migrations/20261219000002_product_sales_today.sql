-- ============================================================================
-- Lilia Store — Product Sales Today (per-item daily sales log)
-- Run in Supabase Dashboard -> SQL Editor. Safe to re-run.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.product_sales (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sale_date DATE NOT NULL DEFAULT CURRENT_DATE,
  product_id UUID REFERENCES public.products(id) ON DELETE SET NULL,
  product_name TEXT NOT NULL,
  category TEXT NOT NULL
    CHECK (category IN ('ICE', 'Aice Ice Cream', 'General Tindahan')),
  quantity INTEGER NOT NULL CHECK (quantity > 0),
  unit_price NUMERIC(12, 2) NOT NULL CHECK (unit_price >= 0),
  total_amount NUMERIC(12, 2) NOT NULL CHECK (total_amount >= 0),
  recorded_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  recorded_by_name TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_product_sales_date
  ON public.product_sales (sale_date DESC, created_at DESC);

ALTER TABLE public.product_sales ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Product sales readable by active store staff" ON public.product_sales;
CREATE POLICY "Product sales readable by active store staff"
  ON public.product_sales FOR SELECT
  TO authenticated
  USING (public.is_active_store_staff());

DROP POLICY IF EXISTS "Product sales insertable by active store staff" ON public.product_sales;
CREATE POLICY "Product sales insertable by active store staff"
  ON public.product_sales FOR INSERT
  TO authenticated
  WITH CHECK (public.is_active_store_staff());

DROP POLICY IF EXISTS "Product sales updatable by active store staff" ON public.product_sales;
CREATE POLICY "Product sales updatable by active store staff"
  ON public.product_sales FOR UPDATE
  TO authenticated
  USING (public.is_active_store_staff())
  WITH CHECK (public.is_active_store_staff());

DROP POLICY IF EXISTS "Product sales deletable by store owner" ON public.product_sales;
CREATE POLICY "Product sales deletable by store owner"
  ON public.product_sales FOR DELETE
  TO authenticated
  USING (public.is_store_owner());

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.product_sales TO authenticated, service_role;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime')
     AND NOT EXISTS (
       SELECT 1 FROM pg_publication_tables
       WHERE pubname = 'supabase_realtime'
         AND schemaname = 'public'
         AND tablename = 'product_sales'
     ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.product_sales;
  END IF;
END $$;
