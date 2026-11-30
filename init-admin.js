#!/usr/bin/env node
// ============================================================================
// NAMAL BOOK STORE - SECURE INITIAL ADMIN CREATION SCRIPT
// Run from terminal: node scripts/init-admin.js [email] [password]
// ============================================================================

require('dotenv').config();
const { createClient } = require('@supabase/supabase-js');

const supabaseUrl = process.env.SUPABASE_URL || process.env.NEXT_PUBLIC_SUPABASE_URL;
const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY;

if (!supabaseUrl || !serviceRoleKey || serviceRoleKey.includes('dummy_')) {
  console.error('\n❌ ERROR: SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY must be set in your .env file.');
  console.error('Please copy .env.example to .env and insert your real project credentials from Supabase Dashboard > Project Settings > API.\n');
  process.exit(1);
}

const supabaseAdmin = createClient(supabaseUrl, serviceRoleKey, {
  auth: { autoRefreshToken: false, persistSession: false }
});

const adminEmail = process.argv[2] || 'admin@namal.pk';
const adminPassword = process.argv[3] || 'Namal@Admin2026!';
const adminRole = 'super_admin';

async function bootstrapAdmin() {
  console.log(`\n========================================================`);
  console.log(` SECURE ADMIN INITIALIZATION - NAMAL BOOK STORE`);
  console.log(`========================================================`);
  console.log(`Target Email: ${adminEmail}`);
  console.log(`Target Role:  ${adminRole}\n`);

  try {
    let userId = null;

    // 1. Check if user already exists in auth.users
    console.log('1. Checking for existing user in Supabase Auth...');
    const { data: usersData, error: listError } = await supabaseAdmin.auth.admin.listUsers();
    
    if (!listError && usersData?.users) {
      const existing = usersData.users.find(u => u.email.toLowerCase() === adminEmail.toLowerCase());
      if (existing) {
        userId = existing.id;
        console.log(`   Found existing user account (UUID: ${userId}).`);
        
        // Update password to ensure it matches
        await supabaseAdmin.auth.admin.updateUserById(userId, {
          password: adminPassword,
          email_confirm: true
        });
        console.log('   Updated user password and verified email.');
      }
    }

    // 2. If user does not exist, create a new verified user account
    if (!userId) {
      console.log('2. Creating new user account in Supabase Auth...');
      const { data: newUser, error: createError } = await supabaseAdmin.auth.admin.createUser({
        email: adminEmail,
        password: adminPassword,
        email_confirm: true,
        user_metadata: { full_name: 'Namal Super Administrator' }
      });

      if (createError) {
        throw new Error('Failed to create auth user: ' + createError.message);
      }

      userId = newUser.user.id;
      console.log(`   Successfully created user (UUID: ${userId}).`);
    }

    // 3. Insert or update admin_roles table with super_admin permission
    console.log('3. Assigning super_admin privileges in public.admin_roles table...');
    const { data: roleRecord, error: roleError } = await supabaseAdmin
      .from('admin_roles')
      .upsert({
        user_id: userId,
        role: adminRole
      }, { onConflict: 'user_id' })
      .select()
      .single();

    if (roleError) {
      throw new Error('Failed to assign admin role: ' + roleError.message);
    }

    console.log('\n========================================================');
    console.log(' ✅ SUPER ADMIN ACCOUNT CONFIGURED SUCCESSFULLY!');
    console.log('========================================================');
    console.log(` Email:    ${adminEmail}`);
    console.log(` Password: ${adminPassword}`);
    console.log(` Role:     ${roleRecord.role}`);
    console.log(` User ID:  ${userId}`);
    console.log(`\nYou can now sign in securely at:`);
    console.log(` http://localhost:3000/admin-login.html\n`);

  } catch (err) {
    console.error('\n❌ Initialization failed:', err.message);
    process.exit(1);
  }
}

bootstrapAdmin();
