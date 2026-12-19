-- ============================================================================
-- Lilia Store — Fix "Account Not Active" (missing / inactive profiles)
-- Run in Supabase Dashboard -> SQL Editor. Safe to re-run.
-- ============================================================================

-- 1. Create a profile for every auth user that has none (default role: manager)
INSERT INTO public.profiles (id, email, full_name, role, active)
SELECT u.id,
       u.email,
       COALESCE(NULLIF(u.raw_user_meta_data->>'full_name', ''), split_part(u.email, '@', 1)),
       CASE WHEN u.raw_user_meta_data->>'role' = 'owner' THEN 'owner' ELSE 'manager' END,
       TRUE
FROM auth.users u
LEFT JOIN public.profiles p ON p.id = u.id
WHERE p.id IS NULL;

-- 2. Make sure the two store accounts have the right role and are active
UPDATE public.profiles SET role = 'owner',   active = TRUE WHERE email = 'owner@gmail.com';
UPDATE public.profiles SET role = 'manager', active = TRUE WHERE email = 'manager@gmail.com';

-- 3. Table privileges for the API roles
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO authenticated, service_role;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated, service_role;

-- 4. Check the result: every row should show active = true
SELECT u.email, p.role, p.active, (p.id IS NOT NULL) AS has_profile
FROM auth.users u
LEFT JOIN public.profiles p ON p.id = u.id
ORDER BY u.created_at;
