-- ============================================================================
-- Lilia Store Management System — Sample Seed Data
-- Run after applying 20261213000001_initial_lilia_store_schema.sql
-- ============================================================================

-- Sample Products (with Bundles, Cost/Selling Prices, Low-Stock & Expiration Alerts)
INSERT INTO public.products (
  name, sku, category, bundle_unit, bundle_size, cost_price, selling_price,
  stock_quantity, low_stock_threshold, expiration_date
) VALUES
  ('Aice Chocolate Crispy', 'AICE-CHOC-01', 'Aice Ice Cream', 'box', 24, 312.00, 18.00, 48, 15, CURRENT_DATE + INTERVAL '45 days'),
  ('Aice Strawberry Crispy', 'AICE-STRW-02', 'Aice Ice Cream', 'box', 24, 312.00, 18.00, 10, 15, CURRENT_DATE + INTERVAL '10 days'),
  ('Aice Mochi Vanilla', 'AICE-MOCH-03', 'Aice Ice Cream', 'box', 30, 360.00, 15.00, 6, 12, CURRENT_DATE + INTERVAL '5 days'),
  ('Selecta Ice Cream 1.3L Double Dutch', 'ICC-SEL-13', 'Ice Cream Container', 'container', 1, 215.00, 265.00, 8, 4, CURRENT_DATE + INTERVAL '60 days'),
  ('Magnolia Ice Cream 1.5L Mango', 'ICC-MAG-15', 'Ice Cream Container', 'container', 1, 230.00, 285.00, 3, 5, CURRENT_DATE + INTERVAL '12 days'),
  ('Lucky Me Pancit Canton Original', 'TIN-LM-01', 'General Tindahan', 'pack', 6, 72.00, 15.00, 36, 12, CURRENT_DATE + INTERVAL '180 days'),
  ('Coca-Cola Mismo 295ml', 'TIN-COK-01', 'General Tindahan', 'case', 12, 168.00, 20.00, 10, 12, CURRENT_DATE + INTERVAL '9 days'),
  ('Nescafe 3-in-1 Original Twin Pack', 'TIN-NES-01', 'General Tindahan', 'pack', 10, 125.00, 16.00, 40, 15, CURRENT_DATE + INTERVAL '240 days'),
  ('Bear Brand Swak Pack 33g', 'TIN-BBS-01', 'General Tindahan', 'pack', 12, 132.00, 14.00, 4, 10, CURRENT_DATE + INTERVAL '3 days');

-- Sample Customers with Utang
WITH inserted_customers AS (
  INSERT INTO public.customers (name, phone, notes) VALUES
    ('Aling Nena Reyes', '0917-555-0101', 'Regular neighbor customer'),
    ('Kuya Jun Santos', '0918-555-0202', 'Tricycle driver - pays every Friday'),
    ('Marites Dela Cruz', '0919-555-0303', 'Sari-sari bulk buyer'),
    ('Bong Villanueva', '0920-555-0404', 'Construction worker nearby')
  RETURNING id, name
)
INSERT INTO public.utang_transactions (customer_id, type, amount, items_description, transaction_date, recorded_by_name)
SELECT id, 'credit', 245.00, '2x Aice Chocolate Crispy, 1kg Sugar, 3x Pancit Canton', NOW() - INTERVAL '3 days', 'Store Manager'
FROM inserted_customers WHERE name = 'Aling Nena Reyes'
UNION ALL
SELECT id, 'payment', 100.00, 'Partial payment (cash)', NOW() - INTERVAL '1 day', 'Store Manager'
FROM inserted_customers WHERE name = 'Aling Nena Reyes'
UNION ALL
SELECT id, 'credit', 180.00, '4x Coca-Cola Mismo, 2x Nescafe Twin, 2x Bread', NOW() - INTERVAL '2 days', 'Store Manager'
FROM inserted_customers WHERE name = 'Kuya Jun Santos'
UNION ALL
SELECT id, 'credit', 550.00, '2x Magnolia Ice Cream 1.5L', NOW() - INTERVAL '4 days', 'Store Manager'
FROM inserted_customers WHERE name = 'Marites Dela Cruz'
UNION ALL
SELECT id, 'payment', 300.00, 'Partial settlement', NOW() - INTERVAL '12 hours', 'Store Manager'
FROM inserted_customers WHERE name = 'Marites Dela Cruz'
UNION ALL
SELECT id, 'credit', 95.00, '5x Aice Mochi Vanilla, 1x Bottled Water', NOW() - INTERVAL '5 hours', 'Store Manager'
FROM inserted_customers WHERE name = 'Bong Villanueva';

-- Sample Daily Sales (last 7 days + today)
INSERT INTO public.daily_sales (sale_date, category, amount, notes, recorded_by_name) VALUES
  (CURRENT_DATE, 'Ice Cream Container', 1380.00, '5 containers sold (morning & afternoon)', 'Store Manager'),
  (CURRENT_DATE, 'Aice Ice Cream', 940.00, 'Steady afternoon school rush', 'Store Manager'),
  (CURRENT_DATE, 'General Tindahan', 3420.00, 'Groceries, softdrinks, load, snacks', 'Store Manager'),
  (CURRENT_DATE - INTERVAL '1 day', 'Ice Cream Container', 1100.00, '4 containers sold', 'Store Manager'),
  (CURRENT_DATE - INTERVAL '1 day', 'Aice Ice Cream', 1120.00, 'Hot weather boost', 'Store Manager'),
  (CURRENT_DATE - INTERVAL '1 day', 'General Tindahan', 3150.00, 'Regular daily sales', 'Store Manager'),
  (CURRENT_DATE - INTERVAL '2 days', 'Ice Cream Container', 850.00, '3 containers sold', 'Store Manager'),
  (CURRENT_DATE - INTERVAL '2 days', 'Aice Ice Cream', 780.00, 'Regular sales', 'Store Manager'),
  (CURRENT_DATE - INTERVAL '2 days', 'General Tindahan', 2890.00, 'Regular daily sales', 'Store Manager'),
  (CURRENT_DATE - INTERVAL '3 days', 'Ice Cream Container', 1650.00, 'Weekend party orders', 'Store Manager'),
  (CURRENT_DATE - INTERVAL '3 days', 'Aice Ice Cream', 1350.00, 'Weekend rush', 'Store Manager'),
  (CURRENT_DATE - INTERVAL '3 days', 'General Tindahan', 4100.00, 'Weekend groceries', 'Store Manager');
