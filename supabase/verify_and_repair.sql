-- ============================================================================
-- Lilia Store — VERIFY & REPAIR database (safe to re-run any time)
-- Run in Supabase Dashboard -> SQL Editor. The LAST result table is the report:
-- every row must say OK.
-- Prerequisite: 20261213000001_initial_lilia_store_schema.sql has been run.
-- ============================================================================

-- 1. Categories: ICE, Aice Ice Cream, General Tindahan -------------------------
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

-- 2. Table privileges for the API roles (RLS still restricts rows) --------------
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO authenticated, service_role;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.is_active_store_staff() TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_store_owner() TO authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
  GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO authenticated, service_role;

-- 3. Realtime: add each table separately (one existing table must not block others)
DO $$
DECLARE t TEXT;
BEGIN
  FOREACH t IN ARRAY ARRAY['customers', 'utang_transactions', 'products', 'daily_sales']
  LOOP
    IF NOT EXISTS (
      SELECT 1 FROM pg_publication_tables
      WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = t
    ) THEN
      EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE public.%I', t);
    END IF;
  END LOOP;
END $$;

-- 4. Security: a manager must not be able to promote themselves to owner ---------
CREATE OR REPLACE FUNCTION public.protect_profile_privileges()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF (NEW.role IS DISTINCT FROM OLD.role OR NEW.active IS DISTINCT FROM OLD.active)
     AND auth.uid() IS NOT NULL
     AND NOT public.is_store_owner() THEN
    RAISE EXCEPTION 'Only the store owner can change role or active status';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_protect_profile_privileges ON public.profiles;
CREATE TRIGGER trg_protect_profile_privileges
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.protect_profile_privileges();

-- 5. Profiles: every auth user needs one; store accounts must be active ----------
INSERT INTO public.profiles (id, email, full_name, role, active)
SELECT u.id, u.email,
       COALESCE(NULLIF(u.raw_user_meta_data->>'full_name', ''), split_part(u.email, '@', 1)),
       CASE WHEN u.raw_user_meta_data->>'role' = 'owner' THEN 'owner' ELSE 'manager' END,
       TRUE
FROM auth.users u
LEFT JOIN public.profiles p ON p.id = u.id
WHERE p.id IS NULL;

UPDATE public.profiles SET role = 'owner',   active = TRUE WHERE email = 'owner@gmail.com';
UPDATE public.profiles SET role = 'manager', active = TRUE WHERE email = 'manager@gmail.com';

-- 6. Recompute every customer's running balance from their transactions ---------
UPDATE public.customers c
SET total_balance = GREATEST(COALESCE((
      SELECT SUM(CASE WHEN t.type = 'credit' THEN t.amount ELSE -t.amount END)
      FROM public.utang_transactions t WHERE t.customer_id = c.id), 0), 0),
    last_transaction_at = (
      SELECT MAX(t.transaction_date) FROM public.utang_transactions t WHERE t.customer_id = c.id);

-- ============================================================================
-- REPORT — every status should be OK
-- ============================================================================
SELECT check_name, status, detail FROM (
  SELECT 1 AS ord, 'table ' || t AS check_name,
         CASE WHEN to_regclass('public.' || t) IS NOT NULL THEN 'OK' ELSE 'FAIL' END AS status,
         'exists' AS detail
  FROM unnest(ARRAY['profiles','customers','utang_transactions','products',
                    'inventory_movements','daily_sales']) AS t

  UNION ALL
  SELECT 2, 'RLS enabled: ' || c.relname,
         CASE WHEN c.relrowsecurity THEN 'OK' ELSE 'FAIL' END, ''
  FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public'
    AND c.relname IN ('profiles','customers','utang_transactions','products',
                      'inventory_movements','daily_sales')

  UNION ALL
  SELECT 3, 'realtime: ' || t,
         CASE WHEN EXISTS (SELECT 1 FROM pg_publication_tables
                           WHERE pubname = 'supabase_realtime' AND schemaname = 'public'
                             AND tablename = t) THEN 'OK' ELSE 'FAIL' END, ''
  FROM unnest(ARRAY['customers','utang_transactions','products','daily_sales']) AS t

  UNION ALL
  SELECT 4, 'authenticated can SELECT ' || t,
         CASE WHEN has_table_privilege('authenticated', 'public.' || t, 'SELECT')
              THEN 'OK' ELSE 'FAIL' END, ''
  FROM unnest(ARRAY['profiles','customers','utang_transactions','products',
                    'inventory_movements','daily_sales']) AS t

  UNION ALL
  SELECT 5, 'balance trigger on utang_transactions',
         CASE WHEN EXISTS (SELECT 1 FROM pg_trigger
                           WHERE tgname = 'trg_recalculate_customer_utang'
                             AND NOT tgisinternal) THEN 'OK' ELSE 'FAIL' END, ''

  UNION ALL
  SELECT 6, 'signup trigger on auth.users',
         CASE WHEN EXISTS (SELECT 1 FROM pg_trigger
                           WHERE tgname = 'on_auth_user_created'
                             AND NOT tgisinternal) THEN 'OK' ELSE 'FAIL' END, ''

  UNION ALL
  SELECT 7, 'account ' || e || ' (profile active, role ' || r || ')',
         CASE WHEN EXISTS (SELECT 1 FROM public.profiles
                           WHERE email = e AND role = r AND active) THEN 'OK'
              ELSE 'FAIL - run create_accounts.sql' END, ''
  FROM (VALUES ('owner@gmail.com','owner'), ('manager@gmail.com','manager')) AS v(e, r)

  UNION ALL
  SELECT 8, 'auth users without profile',
         CASE WHEN COUNT(*) = 0 THEN 'OK' ELSE 'FAIL' END, COUNT(*)::text
  FROM auth.users u LEFT JOIN public.profiles p ON p.id = u.id WHERE p.id IS NULL

  UNION ALL
  SELECT 9, 'products/sales with unknown category',
         CASE WHEN (SELECT COUNT(*) FROM public.products
                    WHERE category NOT IN ('ICE','Aice Ice Cream','General Tindahan'))
                 + (SELECT COUNT(*) FROM public.daily_sales
                    WHERE category NOT IN ('ICE','Aice Ice Cream','General Tindahan')) = 0
              THEN 'OK' ELSE 'FAIL' END, ''

  UNION ALL
  SELECT 10, 'row count: ' || tbl, 'INFO', n::text
  FROM (
    SELECT 'profiles' AS tbl, COUNT(*) AS n FROM public.profiles
    UNION ALL SELECT 'customers', COUNT(*) FROM public.customers
    UNION ALL SELECT 'utang_transactions', COUNT(*) FROM public.utang_transactions
    UNION ALL SELECT 'products', COUNT(*) FROM public.products
    UNION ALL SELECT 'daily_sales', COUNT(*) FROM public.daily_sales
  ) counts
) report
ORDER BY ord, check_name;
