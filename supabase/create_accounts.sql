-- ============================================================================
-- Lilia Store Management System — Create / Reset Owner & Manager Accounts
-- Run this in Supabase Dashboard -> SQL Editor AFTER running the schema migration.
--
--   Owner   (Web Portal)  : owner@gmail.com   / Lilia@2026!
--   Manager (Mobile App)  : manager@gmail.com / Sandy@2026!
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Make the signup trigger tolerant of an already-used username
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

  IF v_username IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.profiles WHERE username = v_username AND id <> NEW.id
  ) THEN
    v_username := NULL;
  END IF;

  INSERT INTO public.profiles (id, username, email, full_name, role, active)
  VALUES (NEW.id, v_username, NEW.email, v_full_name, v_role, TRUE)
  ON CONFLICT (id) DO UPDATE
    SET email = EXCLUDED.email,
        full_name = COALESCE(NULLIF(EXCLUDED.full_name, ''), public.profiles.full_name),
        updated_at = NOW();

  RETURN NEW;
END;
$$;

-- Remove the old demo accounts created earlier (profiles cascade-delete)
DELETE FROM auth.users WHERE email IN ('owner@liliastore.ph', 'manager@liliastore.ph');

DO $$
DECLARE
  v_owner_id UUID;
  v_manager_id UUID;
BEGIN
  -- 1. Store Owner Account (Web Portal: /owner/login.html)
  SELECT id INTO v_owner_id FROM auth.users WHERE email = 'owner@gmail.com';
  IF v_owner_id IS NULL THEN
    v_owner_id := gen_random_uuid();
    INSERT INTO auth.users (
      instance_id, id, aud, role, email, encrypted_password,
      email_confirmed_at, confirmation_token, recovery_token,
      email_change_token_new, email_change,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at
    ) VALUES (
      '00000000-0000-0000-0000-000000000000',
      v_owner_id,
      'authenticated',
      'authenticated',
      'owner@gmail.com',
      crypt('Lilia@2026!', gen_salt('bf')),
      NOW(), '', '', '', '',
      '{"provider":"email","providers":["email"]}'::jsonb,
      '{"role":"owner","full_name":"Lilia Store Owner","username":"owner"}'::jsonb,
      NOW(), NOW()
    );
  ELSE
    UPDATE auth.users
    SET encrypted_password = crypt('Lilia@2026!', gen_salt('bf')),
        email_confirmed_at = COALESCE(email_confirmed_at, NOW()),
        updated_at = NOW()
    WHERE id = v_owner_id;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM auth.identities WHERE user_id = v_owner_id AND provider = 'email'
  ) THEN
    INSERT INTO auth.identities (
      id, user_id, identity_data, provider, provider_id,
      last_sign_in_at, created_at, updated_at
    ) VALUES (
      gen_random_uuid(),
      v_owner_id,
      jsonb_build_object('sub', v_owner_id::text, 'email', 'owner@gmail.com'),
      'email',
      v_owner_id::text,
      NOW(), NOW(), NOW()
    );
  END IF;

  -- 2. Store Manager Account (Mobile App)
  SELECT id INTO v_manager_id FROM auth.users WHERE email = 'manager@gmail.com';
  IF v_manager_id IS NULL THEN
    v_manager_id := gen_random_uuid();
    INSERT INTO auth.users (
      instance_id, id, aud, role, email, encrypted_password,
      email_confirmed_at, confirmation_token, recovery_token,
      email_change_token_new, email_change,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at
    ) VALUES (
      '00000000-0000-0000-0000-000000000000',
      v_manager_id,
      'authenticated',
      'authenticated',
      'manager@gmail.com',
      crypt('Sandy@2026!', gen_salt('bf')),
      NOW(), '', '', '', '',
      '{"provider":"email","providers":["email"]}'::jsonb,
      '{"role":"manager","full_name":"Lilia Store Manager","username":"manager"}'::jsonb,
      NOW(), NOW()
    );
  ELSE
    UPDATE auth.users
    SET encrypted_password = crypt('Sandy@2026!', gen_salt('bf')),
        email_confirmed_at = COALESCE(email_confirmed_at, NOW()),
        updated_at = NOW()
    WHERE id = v_manager_id;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM auth.identities WHERE user_id = v_manager_id AND provider = 'email'
  ) THEN
    INSERT INTO auth.identities (
      id, user_id, identity_data, provider, provider_id,
      last_sign_in_at, created_at, updated_at
    ) VALUES (
      gen_random_uuid(),
      v_manager_id,
      jsonb_build_object('sub', v_manager_id::text, 'email', 'manager@gmail.com'),
      'email',
      v_manager_id::text,
      NOW(), NOW(), NOW()
    );
  END IF;

  -- Free the usernames if some other profile still holds them
  UPDATE public.profiles SET username = NULL
  WHERE username IN ('owner', 'manager') AND id NOT IN (v_owner_id, v_manager_id);

  -- Ensure profiles exist with exact roles
  INSERT INTO public.profiles (id, username, email, full_name, role, active)
  VALUES
    (v_owner_id, 'owner', 'owner@gmail.com', 'Lilia Store Owner', 'owner', TRUE),
    (v_manager_id, 'manager', 'manager@gmail.com', 'Lilia Store Manager', 'manager', TRUE)
  ON CONFLICT (id) DO UPDATE
    SET username = EXCLUDED.username,
        email = EXCLUDED.email,
        role = EXCLUDED.role,
        active = TRUE,
        updated_at = NOW();
END $$;

-- Ensure API roles have table privileges in schema public
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO authenticated, service_role;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated, service_role;
