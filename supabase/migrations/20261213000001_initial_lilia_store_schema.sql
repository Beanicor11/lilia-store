-- ============================================================================
-- Lilia Store Management System — Initial Real-Time Database Schema
-- Shared backend for Store Manager Mobile App (Flutter) & Store Owner Web Portal
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ----------------------------------------------------------------------------
-- 1. Profiles & Role-Based Access Control (Owner / Manager)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  username TEXT UNIQUE,
  email TEXT NOT NULL,
  full_name TEXT NOT NULL DEFAULT '',
  role TEXT NOT NULL DEFAULT 'manager' CHECK (role IN ('owner', 'manager')),
  active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

CREATE OR REPLACE FUNCTION public.is_active_store_staff()
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE id = auth.uid()
      AND active = TRUE
      AND role IN ('owner', 'manager')
  );
$$;

CREATE OR REPLACE FUNCTION public.is_store_owner()
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE id = auth.uid()
      AND active = TRUE
      AND role = 'owner'
  );
$$;

-- Automatically create a profile row when a new auth user signs up
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_role TEXT;
  v_full_name TEXT;
  v_username TEXT;
BEGIN
  v_role := COALESCE(NEW.raw_user_meta_data->>'role', 'manager');
  IF v_role NOT IN ('owner', 'manager') THEN
    v_role := 'manager';
  END IF;

  v_full_name := COALESCE(NULLIF(TRIM(NEW.raw_user_meta_data->>'full_name'), ''), split_part(NEW.email, '@', 1));
  v_username := NULLIF(TRIM(NEW.raw_user_meta_data->>'username'), '');

  INSERT INTO public.profiles (id, username, email, full_name, role, active)
  VALUES (NEW.id, v_username, NEW.email, v_full_name, v_role, TRUE)
  ON CONFLICT (id) DO UPDATE
    SET email = EXCLUDED.email,
        full_name = COALESCE(NULLIF(EXCLUDED.full_name, ''), public.profiles.full_name),
        updated_at = NOW();

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

DROP POLICY IF EXISTS "Profiles readable by active store staff" ON public.profiles;
CREATE POLICY "Profiles readable by active store staff"
  ON public.profiles FOR SELECT
  TO authenticated
  USING (id = auth.uid() OR public.is_active_store_staff());

DROP POLICY IF EXISTS "Owners can update profiles" ON public.profiles;
CREATE POLICY "Owners can update profiles"
  ON public.profiles FOR UPDATE
  TO authenticated
  USING (public.is_store_owner() OR id = auth.uid())
  WITH CHECK (public.is_store_owner() OR id = auth.uid());

-- ----------------------------------------------------------------------------
-- 2. Utang (Credit) Tracker: Customers & Transactions
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.customers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  phone TEXT NOT NULL DEFAULT '',
  notes TEXT NOT NULL DEFAULT '',
  total_balance NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
  last_transaction_at TIMESTAMPTZ,
  created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_customers_name ON public.customers USING gin (to_tsvector('simple', name));
CREATE INDEX IF NOT EXISTS idx_customers_balance ON public.customers (total_balance DESC);

ALTER TABLE public.customers ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Customers readable by active store staff" ON public.customers;
CREATE POLICY "Customers readable by active store staff"
  ON public.customers FOR SELECT
  TO authenticated
  USING (public.is_active_store_staff());

DROP POLICY IF EXISTS "Customers writable by active store staff" ON public.customers;
CREATE POLICY "Customers writable by active store staff"
  ON public.customers FOR INSERT
  TO authenticated
  WITH CHECK (public.is_active_store_staff());

DROP POLICY IF EXISTS "Customers updatable by active store staff" ON public.customers;
CREATE POLICY "Customers updatable by active store staff"
  ON public.customers FOR UPDATE
  TO authenticated
  USING (public.is_active_store_staff())
  WITH CHECK (public.is_active_store_staff());

DROP POLICY IF EXISTS "Customers deletable by store owner" ON public.customers;
CREATE POLICY "Customers deletable by store owner"
  ON public.customers FOR DELETE
  TO authenticated
  USING (public.is_store_owner());

CREATE TABLE IF NOT EXISTS public.utang_transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id UUID NOT NULL REFERENCES public.customers(id) ON DELETE CASCADE,
  type TEXT NOT NULL CHECK (type IN ('credit', 'payment')),
  amount NUMERIC(12, 2) NOT NULL CHECK (amount > 0),
  items_description TEXT NOT NULL DEFAULT '',
  transaction_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  recorded_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  recorded_by_name TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_utang_tx_customer_date ON public.utang_transactions (customer_id, transaction_date DESC);

ALTER TABLE public.utang_transactions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Utang transactions readable by active store staff" ON public.utang_transactions;
CREATE POLICY "Utang transactions readable by active store staff"
  ON public.utang_transactions FOR SELECT
  TO authenticated
  USING (public.is_active_store_staff());

DROP POLICY IF EXISTS "Utang transactions insertable by active store staff" ON public.utang_transactions;
CREATE POLICY "Utang transactions insertable by active store staff"
  ON public.utang_transactions FOR INSERT
  TO authenticated
  WITH CHECK (public.is_active_store_staff());

DROP POLICY IF EXISTS "Utang transactions deletable by store owner" ON public.utang_transactions;
CREATE POLICY "Utang transactions deletable by store owner"
  ON public.utang_transactions FOR DELETE
  TO authenticated
  USING (public.is_store_owner());

-- Trigger: Automatically recalculate customer running total_balance & last_transaction_at
CREATE OR REPLACE FUNCTION public.recalculate_customer_utang_balance()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_customer_id UUID;
  v_balance NUMERIC(12, 2);
  v_last_tx TIMESTAMPTZ;
BEGIN
  v_customer_id := COALESCE(NEW.customer_id, OLD.customer_id);

  SELECT
    COALESCE(SUM(CASE WHEN type = 'credit' THEN amount ELSE -amount END), 0.00),
    MAX(transaction_date)
  INTO v_balance, v_last_tx
  FROM public.utang_transactions
  WHERE customer_id = v_customer_id;

  UPDATE public.customers
  SET total_balance = GREATEST(v_balance, 0.00),
      last_transaction_at = v_last_tx,
      updated_at = NOW()
  WHERE id = v_customer_id;

  RETURN COALESCE(NEW, OLD);
END;
$$;

DROP TRIGGER IF EXISTS trg_recalculate_customer_utang ON public.utang_transactions;
CREATE TRIGGER trg_recalculate_customer_utang
  AFTER INSERT OR UPDATE OR DELETE ON public.utang_transactions
  FOR EACH ROW EXECUTE FUNCTION public.recalculate_customer_utang_balance();

-- ----------------------------------------------------------------------------
-- 3. Inventory & Bundle Management
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.products (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  sku TEXT NOT NULL DEFAULT '',
  category TEXT NOT NULL DEFAULT 'General Tindahan'
    CHECK (category IN ('Ice Cream Container', 'Aice Ice Cream', 'General Tindahan')),
  bundle_unit TEXT NOT NULL DEFAULT 'piece',
  bundle_size INTEGER NOT NULL DEFAULT 1 CHECK (bundle_size >= 1),
  cost_price NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (cost_price >= 0),
  selling_price NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (selling_price >= 0),
  stock_quantity INTEGER NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
  low_stock_threshold INTEGER NOT NULL DEFAULT 5 CHECK (low_stock_threshold >= 0),
  expiration_date DATE,
  active BOOLEAN NOT NULL DEFAULT TRUE,
  created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_products_category ON public.products (category);
CREATE INDEX IF NOT EXISTS idx_products_expiration ON public.products (expiration_date) WHERE expiration_date IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_products_stock ON public.products (stock_quantity, low_stock_threshold);

ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Products readable by active store staff" ON public.products;
CREATE POLICY "Products readable by active store staff"
  ON public.products FOR SELECT
  TO authenticated
  USING (public.is_active_store_staff());

DROP POLICY IF EXISTS "Products insertable by active store staff" ON public.products;
CREATE POLICY "Products insertable by active store staff"
  ON public.products FOR INSERT
  TO authenticated
  WITH CHECK (public.is_active_store_staff());

DROP POLICY IF EXISTS "Products updatable by active store staff" ON public.products;
CREATE POLICY "Products updatable by active store staff"
  ON public.products FOR UPDATE
  TO authenticated
  USING (public.is_active_store_staff())
  WITH CHECK (public.is_active_store_staff());

DROP POLICY IF EXISTS "Products deletable by store owner" ON public.products;
CREATE POLICY "Products deletable by store owner"
  ON public.products FOR DELETE
  TO authenticated
  USING (public.is_store_owner());

CREATE TABLE IF NOT EXISTS public.inventory_movements (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id UUID NOT NULL REFERENCES public.products(id) ON DELETE CASCADE,
  change_amount INTEGER NOT NULL,
  previous_quantity INTEGER NOT NULL,
  new_quantity INTEGER NOT NULL,
  reason TEXT NOT NULL DEFAULT 'manual_adjustment',
  recorded_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.inventory_movements ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Inventory movements readable by active store staff" ON public.inventory_movements;
CREATE POLICY "Inventory movements readable by active store staff"
  ON public.inventory_movements FOR SELECT
  TO authenticated
  USING (public.is_active_store_staff());

DROP POLICY IF EXISTS "Inventory movements insertable by active store staff" ON public.inventory_movements;
CREATE POLICY "Inventory movements insertable by active store staff"
  ON public.inventory_movements FOR INSERT
  TO authenticated
  WITH CHECK (public.is_active_store_staff());

-- ----------------------------------------------------------------------------
-- 4. Daily Sales Entry
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.daily_sales (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sale_date DATE NOT NULL DEFAULT CURRENT_DATE,
  category TEXT NOT NULL
    CHECK (category IN ('Ice Cream Container', 'Aice Ice Cream', 'General Tindahan')),
  amount NUMERIC(12, 2) NOT NULL CHECK (amount >= 0),
  notes TEXT NOT NULL DEFAULT '',
  recorded_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  recorded_by_name TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_daily_sales_date ON public.daily_sales (sale_date DESC, category);

ALTER TABLE public.daily_sales ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Daily sales readable by active store staff" ON public.daily_sales;
CREATE POLICY "Daily sales readable by active store staff"
  ON public.daily_sales FOR SELECT
  TO authenticated
  USING (public.is_active_store_staff());

DROP POLICY IF EXISTS "Daily sales insertable by active store staff" ON public.daily_sales;
CREATE POLICY "Daily sales insertable by active store staff"
  ON public.daily_sales FOR INSERT
  TO authenticated
  WITH CHECK (public.is_active_store_staff());

DROP POLICY IF EXISTS "Daily sales updatable by active store staff" ON public.daily_sales;
CREATE POLICY "Daily sales updatable by active store staff"
  ON public.daily_sales FOR UPDATE
  TO authenticated
  USING (public.is_active_store_staff())
  WITH CHECK (public.is_active_store_staff());

DROP POLICY IF EXISTS "Daily sales deletable by store owner" ON public.daily_sales;
CREATE POLICY "Daily sales deletable by store owner"
  ON public.daily_sales FOR DELETE
  TO authenticated
  USING (public.is_store_owner());

-- ----------------------------------------------------------------------------
-- 5. Grants for Supabase API roles (authenticated / anon / service_role)
-- ----------------------------------------------------------------------------
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO authenticated, service_role;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated, service_role;

-- ----------------------------------------------------------------------------
-- 6. Enable Supabase Realtime for Live Sync (Mobile App <-> Web Portal)
-- ----------------------------------------------------------------------------
DO $$
DECLARE t TEXT;
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
    FOREACH t IN ARRAY ARRAY['customers', 'utang_transactions', 'products', 'daily_sales']
    LOOP
      IF NOT EXISTS (
        SELECT 1 FROM pg_publication_tables
        WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = t
      ) THEN
        EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE public.%I', t);
      END IF;
    END LOOP;
  END IF;
END $$;
