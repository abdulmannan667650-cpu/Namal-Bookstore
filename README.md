# NAMAL BOOK STORE — Web Platform

**Brand:** NAMAL BOOK STORE  
**Tagline:** *"Where Every Book Begins a New Journey."*

A luxury editorial e-commerce bookstore web application with complete Supabase PostgreSQL architecture, strict Row Level Security (RLS), and server-verified administrator authentication.

---

## 🚀 Running the Project

### Option A: Node.js Server (Recommended for Full Authentication & API Protection)
```bash
# 1. Install dependencies
npm install

# 2. Start the server
npm start
```
The application will be live at:
- **Storefront:** [http://localhost:3000](http://localhost:3000)
- **Admin Sign In:** [http://localhost:3000/admin-login.html](http://localhost:3000/admin-login.html)
- **Admin Dashboard:** [http://localhost:3000/admin.html](http://localhost:3000/admin.html)

### Option B: Direct Browser / Static Hosting
Open `index.html` directly in your browser. All cart operations, catalog browsing, and client authentication function seamlessly.

---

## 🔒 Security Architecture & Admin Authentication

### 1. Dual-Tier Client Architecture
- **Browser Client (`lib/supabase/browser.js`):** Uses only the public Anon key (`SUPABASE_ANON_KEY`). Safe for browser execution.
- **Server Client (`lib/supabase/server.js`):** Uses the secret Service Role key (`SUPABASE_SERVICE_ROLE_KEY`). Kept strictly on the backend and never exposed to the frontend.

### 2. Multi-Stage Admin Verification
1. **Authentication:** The user logs in via `admin-login.html` using Supabase Auth (`supabase.auth.signInWithPassword`).
2. **Database Verification:** Client tokens are sent as `Authorization: Bearer <token>` to the server endpoint `/api/admin/verify`.
3. **Role Validation:** The server verifies the JWT and queries `public.admin_roles` for an active `super_admin` or `store_manager` role.
4. **Customer Protection:** If a normal customer attempts to sign in through the admin portal, the system immediately rejects the session, signs them out of Supabase, and displays an **Access Denied** notice.
5. **Route Guarding:** Visiting `admin.html` without a verified admin session immediately triggers an unauthorized redirect.

---

## 👑 Secure First Admin Initialization Procedure

To prevent public users from ever self-registering as administrators, admin roles cannot be granted from the client.

### Method 1: Using the Initialization CLI Script (Recommended)
Make sure your `.env` contains your `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY`, then run:
```bash
node scripts/init-admin.js admin@namal.pk "Namal@Admin2026!"
```
This script:
1. Calls the Supabase Admin API to create the user account (or updates existing).
2. Sets `email_confirm: true`.
3. Safely inserts the user into `public.admin_roles` with `role: 'super_admin'`.

### Method 2: Via Supabase SQL Editor
1. In your Supabase Dashboard, create a user under **Authentication > Users**.
2. Go to the **SQL Editor** and run:
```sql
DO $$
DECLARE
    target_user_id UUID;
BEGIN
    SELECT id INTO target_user_id FROM auth.users WHERE email = 'admin@namal.pk';
    INSERT INTO public.admin_roles (user_id, role)
    VALUES (target_user_id, 'super_admin')
    ON CONFLICT (user_id) DO UPDATE SET role = 'super_admin';
END $$;
```

---

## 📁 Key File Structure

```
├── server.js                      # Production HTTP server with Admin Auth Middleware
├── admin-login.html               # Luxury editorial admin sign in page
├── admin.html                     # Route-guarded admin management console
├── lib/
│   └── supabase/
│       ├── browser.js             # Public browser client factory
│       └── server.js              # Secure service-role client & token verifier
├── js/
│   ├── admin-auth.js              # Client auth manager, session handler & route guard
│   ├── components.js              # Reusable UI component renderers
│   ├── cart.js                    # Shopping bag, local storage state & orders
│   └── products.js                # Initial catalog database
├── scripts/
│   └── init-admin.js              # Secure initial super admin setup CLI
├── supabase/
│   ├── full_schema.sql            # Consolidated 1-click database schema & RLS
│   └── migrations/                # Versioned SQL migrations (schema, RLS, seeds)
├── .env                           # Local environment variables
└── .env.example                   # Environment template
```
