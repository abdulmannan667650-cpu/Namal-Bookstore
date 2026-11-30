-- ============================================================================
-- NAMAL BOOK STORE - DIRECT SQL ADMIN INITIALIZATION PROCEDURE
-- Run this in the Supabase Dashboard SQL Editor
-- ============================================================================

-- Step 1: Create or identify your user in Supabase Authentication > Users
-- Step 2: Run this script with your admin email:

DO $$
DECLARE
    target_email TEXT := 'admin@namal.pk'; -- Replace with your desired admin email
    target_user_id UUID;
BEGIN
    -- Look up the UUID of the user from auth.users
    SELECT id INTO target_user_id 
    FROM auth.users 
    WHERE email = target_email;

    IF target_user_id IS NULL THEN
        RAISE EXCEPTION 'User % not found in auth.users. Please sign up the user in Supabase Authentication first.', target_email;
    END IF;

    -- Upsert the super_admin role into admin_roles
    INSERT INTO public.admin_roles (user_id, role)
    VALUES (target_user_id, 'super_admin')
    ON CONFLICT (user_id) DO UPDATE 
    SET role = 'super_admin';

    RAISE NOTICE 'Successfully granted super_admin role to user % (UUID: %)', target_email, target_user_id;
END $$;
