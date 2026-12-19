-- ============================================================================
-- Lilia Store Management System — Create / Reset Owner & Manager Accounts
-- Run this in Supabase Dashboard -> SQL Editor AFTER running the schema migration.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

DO $$
DECLARE
  v_owner_id UUID;
  v_manager_id UUID;
BEGIN
  -- 1. Store Owner Account (Web Portal: /owner/login.html)
  SELECT id INTO v_owner_id FROM auth.users WHERE email = 'owner@liliastore.ph';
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
      'owner@liliastore.ph',
      crypt('Owner@2026!', gen_salt('bf')),
      NOW(), '', '', '', '',
      '{"provider":"email","providers":["email"]}'::jsonb,
      '{"role":"owner","full_name":"Lilia Store Owner","username":"owner"}'::jsonb,
      NOW(), NOW()
    );
  ELSE
    UPDATE auth.users
    SET encrypted_password = crypt('Owner@2026!', gen_salt('bf')),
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
      jsonb_build_object('sub', v_owner_id::text, 'email', 'owner@liliastore.ph'),
      'email',
      v_owner_id::text,
      NOW(), NOW(), NOW()
    );
  END IF;

  -- 2. Store Manager Account (Mobile App)
  SELECT id INTO v_manager_id FROM auth.users WHERE email = 'manager@liliastore.ph';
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
      'manager@liliastore.ph',
      crypt('Manager@2026!', gen_salt('bf')),
      NOW(), '', '', '', '',
      '{"provider":"email","providers":["email"]}'::jsonb,
      '{"role":"manager","full_name":"Lilia Store Manager","username":"manager"}'::jsonb,
      NOW(), NOW()
    );
  ELSE
    UPDATE auth.users
    SET encrypted_password = crypt('Manager@2026!', gen_salt('bf')),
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
      jsonb_build_object('sub', v_manager_id::text, 'email', 'manager@liliastore.ph'),
      'email',
      v_manager_id::text,
      NOW(), NOW(), NOW()
    );
  END IF;

  -- Ensure profiles exist with exact roles
  INSERT INTO public.profiles (id, username, email, full_name, role, active)
  VALUES
    (v_owner_id, 'owner', 'owner@liliastore.ph', 'Lilia Store Owner', 'owner', TRUE),
    (v_manager_id, 'manager', 'manager@liliastore.ph', 'Lilia Store Manager', 'manager', TRUE)
  ON CONFLICT (id) DO UPDATE
    SET role = EXCLUDED.role,
        active = TRUE,
        updated_at = NOW();
END $$;

-- Ensure API roles have table privileges in schema public
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO authenticated, service_role;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated, service_role;
