# Lilia Store Management System

A real-time store management platform for **Lilia Store**, structured after the Security Agency Management System architecture: a **Flutter Mobile App** for the Store Manager, a **Static Web Portal** for the Store Owner, and a **shared Supabase (PostgreSQL + Auth + Realtime + RLS)** backend.

## Architecture

- **`lib/`** — Flutter Mobile App (Store Manager)
  - **Utang (Credit) Tracker**: Add customers, fast search, record utang items/amounts with dates, record partial payments/settlements, and view auto-calculated running balances.
  - **Inventory & Bundle Management**: Add/edit products, define bundle units & sizes (pack, box, case, container), record actual/cost price and retail/selling price, adjust stock levels (`-1`, `+1`, `+1 bundle`), and track expiration dates.
  - **Daily Sales Entry**: Log daily sales categorized into **Ice Cream Container**, **Aice Ice Cream**, and **General Tindahan**.
- **`web/`** — Static Web Portal (Store Owner, Vercel-ready)
  - **Dashboard & KPIs** (`web/owner/dashboard.html`): Today's Total Overall Sales, breakdown by Ice Cream Container, Aice Ice Cream, and General Tindahan, interactive 7-day trend & category mix charts (Chart.js), **Expiration Alerts** (≤ 14 days / expired), and **Low-Stock Alerts**.
  - **Inventory & Bundles** (`web/owner/inventory.html`): Full product catalog with bundle sizes, cost/retail pricing, and live stock status.
  - **Utang Directory** (`web/owner/utang.html`): Customers with active utang, total balance owed, and full transaction history modal.
  - **Downloadable Reports** (`web/owner/reports.html`): Export Sales, Inventory, and Utang reports to **CSV** (UTF-8 BOM) or **PDF** (jsPDF).
- **`supabase/`** — Shared Real-Time Database
  - `supabase/migrations/20261213000001_initial_lilia_store_schema.sql`: Tables (`profiles`, `customers`, `utang_transactions`, `products`, `inventory_movements`, `daily_sales`), automatic running-balance trigger (`trg_recalculate_customer_utang`), Row Level Security (`owner` & `manager` roles), and `supabase_realtime` publication.
  - `supabase/seed.sql`: Sample products, customers, utang transactions, and daily sales.

## Setup

### 1. Supabase Backend
1. Create a Supabase project and run `supabase/migrations/20261213000001_initial_lilia_store_schema.sql` in the SQL Editor (or via `supabase db push`).
2. Optionally run `supabase/seed.sql` for sample store data.
3. Create Owner (`role: "owner"`) and Manager (`role: "manager"`) users in Supabase Auth (or update their `role` in `public.profiles`).

### 2. Web Portal (Store Owner)
1. Set your Supabase URL and publishable/anon key in `web/js/supabase-client.js`.
2. Serve `web/` locally (e.g., `npx serve web`) or deploy `web/` to Vercel.

### 3. Mobile App (Store Manager)
1. Set your Supabase URL and publishable/anon key in `lib/supabase_config.dart` (or pass `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`).
2. Run `flutter pub get` and `flutter run`.
