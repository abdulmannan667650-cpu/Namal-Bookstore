-- ============================================================================
-- NAMAL BOOK STORE - COMPLETE SUPABASE POSTGRESQL ARCHITECTURE
-- One-Click Full Execution Script for Supabase SQL Editor
-- Includes:
--   1. All 14 Core Tables with Foreign Keys, Constraints & Indexes
--   2. Strict Row Level Security (RLS) & Helper Functions
--   3. Seed Data (Categories, Books, Primary Images, Coupons, Rules, Settings)
--   4. Storage Buckets Configuration (book-covers, banners)
--   5. First Admin Bootstrap Helper
-- ============================================================================

-- Step 0: Ensure Required Extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============================================================================
-- 1. PROFILES TABLE (Linked with Supabase auth.users)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email VARCHAR(255) UNIQUE,
    full_name VARCHAR(150),
    phone VARCHAR(35),
    default_address TEXT,
    default_city VARCHAR(100),
    default_province VARCHAR(100) DEFAULT 'Punjab',
    avatar_url TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_profiles_email ON public.profiles(email);

-- ============================================================================
-- 2. CATEGORIES TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL UNIQUE,
    slug VARCHAR(120) NOT NULL UNIQUE,
    description TEXT,
    icon VARCHAR(60) DEFAULT 'bi-book',
    display_order INT NOT NULL DEFAULT 0,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_categories_slug ON public.categories(slug);
CREATE INDEX IF NOT EXISTS idx_categories_active ON public.categories(is_active, display_order);

-- ============================================================================
-- 3. PRODUCTS TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.products (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title VARCHAR(255) NOT NULL,
    slug VARCHAR(280) NOT NULL UNIQUE,
    author VARCHAR(255) NOT NULL,
    description TEXT,
    short_description TEXT,
    category_id UUID REFERENCES public.categories(id) ON DELETE SET NULL,
    original_price NUMERIC(10, 2) CHECK (original_price IS NULL OR original_price >= 0),
    sale_price NUMERIC(10, 2) NOT NULL CHECK (sale_price >= 0),
    stock_quantity INT NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
    sku VARCHAR(60) UNIQUE,
    featured BOOLEAN NOT NULL DEFAULT FALSE,
    bestseller BOOLEAN NOT NULL DEFAULT FALSE,
    new_arrival BOOLEAN NOT NULL DEFAULT FALSE,
    published_status VARCHAR(20) NOT NULL DEFAULT 'published' 
        CHECK (published_status IN ('published', 'draft', 'archived')),
    isbn VARCHAR(40),
    pages INT CHECK (pages IS NULL OR pages > 0),
    language VARCHAR(60) DEFAULT 'Urdu',
    book_format VARCHAR(60) DEFAULT 'Hardcover',
    publisher VARCHAR(180),
    created_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_date TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_products_slug ON public.products(slug);
CREATE INDEX IF NOT EXISTS idx_products_category ON public.products(category_id);
CREATE INDEX IF NOT EXISTS idx_products_published_status ON public.products(published_status);
CREATE INDEX IF NOT EXISTS idx_products_flags ON public.products(featured, bestseller, new_arrival);
CREATE INDEX IF NOT EXISTS idx_products_sale_price ON public.products(sale_price);

-- ============================================================================
-- 4. PRODUCT IMAGES TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.product_images (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    product_id UUID NOT NULL REFERENCES public.products(id) ON DELETE CASCADE,
    image_url TEXT NOT NULL,
    alt_text VARCHAR(255),
    display_order INT NOT NULL DEFAULT 0,
    is_primary BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_product_images_product ON public.product_images(product_id, display_order);

-- ============================================================================
-- 5. ORDERS TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_number VARCHAR(40) NOT NULL UNIQUE,
    customer_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    customer_name VARCHAR(150) NOT NULL,
    phone VARCHAR(35) NOT NULL,
    email VARCHAR(255),
    full_address TEXT NOT NULL,
    city VARCHAR(100) NOT NULL,
    province VARCHAR(100) NOT NULL DEFAULT 'Punjab',
    payment_method VARCHAR(30) NOT NULL DEFAULT 'cod'
        CHECK (payment_method IN ('cod', 'jazzcash', 'easypaisa', 'bank_transfer', 'card')),
    payment_status VARCHAR(30) NOT NULL DEFAULT 'pending'
        CHECK (payment_status IN ('pending', 'paid', 'failed', 'refunded')),
    order_status VARCHAR(30) NOT NULL DEFAULT 'pending'
        CHECK (order_status IN ('pending', 'processing', 'shipped', 'delivered', 'cancelled')),
    subtotal NUMERIC(10, 2) NOT NULL CHECK (subtotal >= 0),
    discount NUMERIC(10, 2) NOT NULL DEFAULT 0.00 CHECK (discount >= 0),
    shipping_charges NUMERIC(10, 2) NOT NULL DEFAULT 0.00 CHECK (shipping_charges >= 0),
    total NUMERIC(10, 2) NOT NULL CHECK (total >= 0),
    tracking_information JSONB NOT NULL DEFAULT '{}'::jsonb,
    notes TEXT,
    created_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_date TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_orders_order_number ON public.orders(order_number);
CREATE INDEX IF NOT EXISTS idx_orders_customer_id ON public.orders(customer_id);
CREATE INDEX IF NOT EXISTS idx_orders_status ON public.orders(order_status, payment_status);
CREATE INDEX IF NOT EXISTS idx_orders_created_date ON public.orders(created_date DESC);

-- ============================================================================
-- 6. ORDER ITEMS TABLE (Preserves Historical Price & Title Snapshots)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.order_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
    product_id UUID REFERENCES public.products(id) ON DELETE SET NULL,
    book_title_snapshot VARCHAR(255) NOT NULL,
    price_snapshot NUMERIC(10, 2) NOT NULL CHECK (price_snapshot >= 0),
    quantity INT NOT NULL CHECK (quantity > 0),
    subtotal NUMERIC(10, 2) NOT NULL CHECK (subtotal >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_order_items_order_id ON public.order_items(order_id);
CREATE INDEX IF NOT EXISTS idx_order_items_product_id ON public.order_items(product_id);

-- ============================================================================
-- 7. COUPONS TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.coupons (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(50) NOT NULL UNIQUE,
    discount_type VARCHAR(20) NOT NULL CHECK (discount_type IN ('percentage', 'fixed')),
    discount_value NUMERIC(10, 2) NOT NULL CHECK (discount_value > 0),
    min_order_amount NUMERIC(10, 2) NOT NULL DEFAULT 0.00 CHECK (min_order_amount >= 0),
    max_discount_amount NUMERIC(10, 2) CHECK (max_discount_amount IS NULL OR max_discount_amount >= 0),
    usage_limit INT CHECK (usage_limit IS NULL OR usage_limit > 0),
    times_used INT NOT NULL DEFAULT 0 CHECK (times_used >= 0),
    valid_from TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    valid_until TIMESTAMPTZ,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_coupons_code ON public.coupons(code);
CREATE INDEX IF NOT EXISTS idx_coupons_active ON public.coupons(is_active, valid_from, valid_until);

-- ============================================================================
-- 8. REVIEWS TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.reviews (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    product_id UUID NOT NULL REFERENCES public.products(id) ON DELETE CASCADE,
    user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    reviewer_name VARCHAR(150) NOT NULL,
    reviewer_city VARCHAR(100),
    rating INT NOT NULL CHECK (rating >= 1 AND rating <= 5),
    comment TEXT NOT NULL,
    is_verified_purchase BOOLEAN NOT NULL DEFAULT FALSE,
    status VARCHAR(20) NOT NULL DEFAULT 'approved' CHECK (status IN ('pending', 'approved', 'rejected')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_reviews_product_id ON public.reviews(product_id, status);

-- ============================================================================
-- 9. BANNERS TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.banners (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title VARCHAR(200) NOT NULL,
    subtitle TEXT,
    link_url TEXT,
    image_url TEXT NOT NULL,
    position VARCHAR(50) NOT NULL DEFAULT 'home_hero' 
        CHECK (position IN ('home_hero', 'promo_strip', 'seasonal_featured', 'sidebar')),
    display_order INT NOT NULL DEFAULT 0,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    start_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    end_date TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 10. BUNDLES TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.bundles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title VARCHAR(200) NOT NULL,
    slug VARCHAR(240) NOT NULL UNIQUE,
    description TEXT,
    bundle_price NUMERIC(10, 2) NOT NULL CHECK (bundle_price >= 0),
    original_total_price NUMERIC(10, 2) CHECK (original_total_price IS NULL OR original_total_price >= 0),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 11. BUNDLE ITEMS TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.bundle_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    bundle_id UUID NOT NULL REFERENCES public.bundles(id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES public.products(id) ON DELETE CASCADE,
    quantity INT NOT NULL DEFAULT 1 CHECK (quantity > 0),
    UNIQUE (bundle_id, product_id)
);

-- ============================================================================
-- 12. SHIPPING RULES TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.shipping_rules (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL,
    city_or_region VARCHAR(100) NOT NULL DEFAULT 'All',
    standard_fee NUMERIC(10, 2) NOT NULL DEFAULT 250.00 CHECK (standard_fee >= 0),
    free_shipping_threshold NUMERIC(10, 2) NOT NULL DEFAULT 2999.00 CHECK (free_shipping_threshold >= 0),
    estimated_days VARCHAR(60) NOT NULL DEFAULT '2-4 business days',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 13. SITE SETTINGS TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.site_settings (
    key VARCHAR(100) PRIMARY KEY,
    value JSONB NOT NULL,
    description TEXT,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 14. ADMIN ROLES TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.admin_roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
    role VARCHAR(40) NOT NULL CHECK (role IN ('super_admin', 'store_manager', 'fulfillment')),
    granted_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_admin_roles_user ON public.admin_roles(user_id, role);

-- ============================================================================
-- AUTOMATED TRIGGERS & FUNCTIONS
-- ============================================================================
CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION public.handle_products_updated_date()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_date = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION public.handle_orders_updated_date()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_date = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_profiles_updated_at ON public.profiles;
CREATE TRIGGER trigger_profiles_updated_at
    BEFORE UPDATE ON public.profiles
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS trigger_categories_updated_at ON public.categories;
CREATE TRIGGER trigger_categories_updated_at
    BEFORE UPDATE ON public.categories
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS trigger_products_updated_date ON public.products;
CREATE TRIGGER trigger_products_updated_date
    BEFORE UPDATE ON public.products
    FOR EACH ROW EXECUTE FUNCTION public.handle_products_updated_date();

DROP TRIGGER IF EXISTS trigger_orders_updated_date ON public.orders;
CREATE TRIGGER trigger_orders_updated_date
    BEFORE UPDATE ON public.orders
    FOR EACH ROW EXECUTE FUNCTION public.handle_orders_updated_date();

-- Trigger: Auth Signup -> Profile creation
CREATE OR REPLACE FUNCTION public.handle_new_user_profile()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, email, full_name, avatar_url)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'name', ''),
        COALESCE(NEW.raw_user_meta_data->>'avatar_url', '')
    )
    ON CONFLICT (id) DO NOTHING;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user_profile();

-- ============================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES & HELPER FUNCTIONS
-- ============================================================================
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.admin_roles
        WHERE user_id = auth.uid()
          AND role IN ('super_admin', 'store_manager', 'fulfillment')
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER STABLE;

CREATE OR REPLACE FUNCTION public.is_super_admin()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.admin_roles
        WHERE user_id = auth.uid()
          AND role = 'super_admin'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER STABLE;

-- Enable RLS
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.product_images ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.order_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.coupons ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.banners ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bundles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bundle_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shipping_rules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.site_settings ENABLE ROW LEVEL SECURITY;

-- 1. admin_roles RLS: Public users can NEVER grant themselves admin privileges
CREATE POLICY "Admins can view their own role"
    ON public.admin_roles FOR SELECT
    USING (auth.uid() = user_id OR public.is_super_admin());

CREATE POLICY "Only super admins can insert admin roles"
    ON public.admin_roles FOR INSERT
    WITH CHECK (public.is_super_admin());

CREATE POLICY "Only super admins can update admin roles"
    ON public.admin_roles FOR UPDATE
    USING (public.is_super_admin());

CREATE POLICY "Only super admins can delete admin roles"
    ON public.admin_roles FOR DELETE
    USING (public.is_super_admin());

-- 2. profiles RLS
CREATE POLICY "Users can read own profile or admin can read all"
    ON public.profiles FOR SELECT
    USING (auth.uid() = id OR public.is_admin());

CREATE POLICY "Users can update own profile"
    ON public.profiles FOR UPDATE
    USING (auth.uid() = id OR public.is_admin())
    WITH CHECK (auth.uid() = id OR public.is_admin());

CREATE POLICY "Users can insert own profile"
    ON public.profiles FOR INSERT
    WITH CHECK (auth.uid() = id OR public.is_admin());

-- 3. categories RLS
CREATE POLICY "Public can view active categories"
    ON public.categories FOR SELECT
    USING (is_active = TRUE OR public.is_admin());

CREATE POLICY "Only admins can manage categories"
    ON public.categories FOR ALL
    USING (public.is_admin()) WITH CHECK (public.is_admin());

-- 4. products RLS
CREATE POLICY "Public can view published products"
    ON public.products FOR SELECT
    USING (published_status = 'published' OR public.is_admin());

CREATE POLICY "Only admins can manage products"
    ON public.products FOR ALL
    USING (public.is_admin()) WITH CHECK (public.is_admin());

-- 5. product_images RLS
CREATE POLICY "Public can view product images"
    ON public.product_images FOR SELECT USING (TRUE);

CREATE POLICY "Only admins can manage product images"
    ON public.product_images FOR ALL
    USING (public.is_admin()) WITH CHECK (public.is_admin());

-- 6. orders RLS: Customers can NEVER view other customers' private orders
CREATE POLICY "Customers can only view their own orders; admins can view all"
    ON public.orders FOR SELECT
    USING (
        (auth.uid() IS NOT NULL AND customer_id = auth.uid())
        OR public.is_admin()
    );

CREATE POLICY "Anyone can create orders during checkout"
    ON public.orders FOR INSERT
    WITH CHECK (
        (auth.uid() IS NULL OR customer_id IS NULL OR customer_id = auth.uid())
    );

CREATE POLICY "Only admins can update order status and tracking"
    ON public.orders FOR UPDATE
    USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "Only super admins can delete orders"
    ON public.orders FOR DELETE
    USING (public.is_super_admin());

-- 7. order_items RLS
CREATE POLICY "Customers can view items of their own orders; admins can view all"
    ON public.order_items FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM public.orders o
            WHERE o.id = order_items.order_id
              AND ((auth.uid() IS NOT NULL AND o.customer_id = auth.uid()) OR public.is_admin())
        )
    );

CREATE POLICY "Order items can be inserted during order placement"
    ON public.order_items FOR INSERT
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.orders o
            WHERE o.id = order_items.order_id
              AND (o.customer_id IS NULL OR o.customer_id = auth.uid() OR public.is_admin())
        )
    );

CREATE POLICY "Only admins can manage order items"
    ON public.order_items FOR ALL
    USING (public.is_admin()) WITH CHECK (public.is_admin());

-- 8. coupons RLS
CREATE POLICY "Public can view active coupons"
    ON public.coupons FOR SELECT
    USING (is_active = TRUE OR public.is_admin());

CREATE POLICY "Only admins can manage coupons"
    ON public.coupons FOR ALL
    USING (public.is_admin()) WITH CHECK (public.is_admin());

-- 9. reviews RLS
CREATE POLICY "Public can view approved reviews"
    ON public.reviews FOR SELECT
    USING (status = 'approved' OR auth.uid() = user_id OR public.is_admin());

CREATE POLICY "Authenticated users or guests can submit reviews"
    ON public.reviews FOR INSERT
    WITH CHECK (auth.uid() IS NULL OR user_id = auth.uid());

CREATE POLICY "Admins can manage reviews"
    ON public.reviews FOR ALL
    USING (public.is_admin()) WITH CHECK (public.is_admin());

-- 10. banners, bundles, shipping_rules, site_settings
CREATE POLICY "Public can view active banners"
    ON public.banners FOR SELECT USING (is_active = TRUE OR public.is_admin());
CREATE POLICY "Only admins can manage banners"
    ON public.banners FOR ALL USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "Public can view active bundles"
    ON public.bundles FOR SELECT USING (is_active = TRUE OR public.is_admin());
CREATE POLICY "Only admins can manage bundles"
    ON public.bundles FOR ALL USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "Public can view bundle items"
    ON public.bundle_items FOR SELECT USING (TRUE);
CREATE POLICY "Only admins can manage bundle items"
    ON public.bundle_items FOR ALL USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "Public can view active shipping rules"
    ON public.shipping_rules FOR SELECT USING (is_active = TRUE OR public.is_admin());
CREATE POLICY "Only admins can manage shipping rules"
    ON public.shipping_rules FOR ALL USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "Public can read site settings"
    ON public.site_settings FOR SELECT USING (TRUE);
CREATE POLICY "Only admins can manage site settings"
    ON public.site_settings FOR ALL USING (public.is_admin()) WITH CHECK (public.is_admin());

-- Secure Guest Order Tracking RPC
CREATE OR REPLACE FUNCTION public.track_order(
    p_order_number VARCHAR(40),
    p_phone VARCHAR(35)
)
RETURNS TABLE (
    order_number VARCHAR(40),
    customer_name VARCHAR(150),
    order_status VARCHAR(30),
    payment_status VARCHAR(30),
    payment_method VARCHAR(30),
    total NUMERIC(10, 2),
    tracking_information JSONB,
    created_date TIMESTAMPTZ
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        o.order_number,
        o.customer_name,
        o.order_status,
        o.payment_status,
        o.payment_method,
        o.total,
        o.tracking_information,
        o.created_date
    FROM public.orders o
    WHERE o.order_number = p_order_number
      AND (
          o.phone = p_phone 
          OR REPLACE(REPLACE(o.phone, '-', ''), ' ', '') = REPLACE(REPLACE(p_phone, '-', ''), ' ', '')
      );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER STABLE;

-- ============================================================================
-- SEED DATA EXECUTION
-- ============================================================================
INSERT INTO public.categories (id, name, slug, description, icon, display_order)
VALUES 
    ('11111111-1111-1111-1111-111111111101', 'Urdu Literature', 'urdu-literature', 'Classical and modern Urdu fiction, novels, and philosophical dramas.', 'bi-book', 1),
    ('11111111-1111-1111-1111-111111111102', 'Islamic & Seerah', 'islamic', 'Authentic Islamic teachings, prophetic biographies, and spiritual enlightenment.', 'bi-moon-stars', 2),
    ('11111111-1111-1111-1111-111111111103', 'Self-Help', 'self-help', 'Actionable frameworks for daily discipline, mindset, habits, and wealth building.', 'bi-lightning-charge', 3),
    ('11111111-1111-1111-1111-111111111104', 'English Fiction', 'fiction', 'Prize-winning international contemporary and classical novels.', 'bi-feather', 4),
    ('11111111-1111-1111-1111-111111111105', 'Academic & Tech', 'academic', 'University textbooks, computer science craftsmanship, and study references.', 'bi-mortarboard', 5),
    ('11111111-1111-1111-1111-111111111106', 'History & Biographies', 'history', 'Fascinating true histories and transformative world biographies.', 'bi-clock-history', 6)
ON CONFLICT (slug) DO UPDATE 
SET name = EXCLUDED.name, description = EXCLUDED.description, icon = EXCLUDED.icon;

INSERT INTO public.products (
    id, title, slug, author, description, short_description, category_id,
    original_price, sale_price, stock_quantity, sku, featured, bestseller,
    new_arrival, published_status, isbn, pages, language, book_format, publisher
)
VALUES
(
    '22222222-2222-2222-2222-222222222201',
    'Namal (2 Volumes)',
    'namal-nimra-ahmed',
    'Nimra Ahmed',
    'Namal is an iconic mystery thriller and socio-spiritual masterpiece by Nimra Ahmed. Centered around murder, courtroom drama, betrayal, Quranic wisdom, and redemption, this novel is one of the most celebrated reads in modern Urdu literature.',
    'Iconic mystery thriller and spiritual masterpiece in 2 deluxe hardcover volumes.',
    '11111111-1111-1111-1111-111111111101',
    2850.00, 2450.00, 45, 'NAM-URD-001', TRUE, TRUE, FALSE, 'published',
    '978-9696620549', 1248, 'Urdu', 'Hardcover', 'Ilm-o-Irfan Publishers'
),
(
    '22222222-2222-2222-2222-222222222202',
    'Peer-e-Kamil (The Perfect Mentor)',
    'peer-e-kamil-umera-ahmed',
    'Umera Ahmed',
    'Peer-e-Kamil follows the parallel spiritual journeys of Imama Hashim and Salar Sikandar. A profound narrative examining destiny, faith, and transformative love.',
    'A landmark novel examining destiny, faith, and transformative spiritual love.',
    '11111111-1111-1111-1111-111111111101',
    2100.00, 1850.00, 60, 'NAM-URD-002', TRUE, TRUE, FALSE, 'published',
    '978-9699150005', 580, 'Urdu', 'Hardcover', 'Alif Kitab'
),
(
    '22222222-2222-2222-2222-222222222203',
    'Atomic Habits',
    'atomic-habits-james-clear',
    'James Clear',
    'No matter your goals, Atomic Habits offers a proven framework for improving every day. Learn how tiny changes can lead to remarkable results.',
    'Tiny changes, remarkable results: an easy and proven way to build good habits.',
    '11111111-1111-1111-1111-111111111103',
    1950.00, 1650.00, 35, 'NAM-SH-001', TRUE, TRUE, FALSE, 'published',
    '978-0735211292', 320, 'English', 'Paperback', 'Penguin Random House'
),
(
    '22222222-2222-2222-2222-222222222204',
    'The Sealed Nectar (Ar-Raheeq Al-Makhtum)',
    'the-sealed-nectar',
    'Safi-ur-Rahman Mubarakpuri',
    'An authentic and award-winning biography of the Prophet Muhammad (Peace Be Upon Him), honored by the Muslim World League. Essential for every home library.',
    'Deluxe authoritative biography of the Holy Prophet (PBUH).',
    '11111111-1111-1111-1111-111111111102',
    2300.00, 1950.00, 50, 'NAM-ISL-001', TRUE, TRUE, FALSE, 'published',
    '978-9960899558', 656, 'English / Urdu', 'Deluxe Hardcover', 'Darussalam'
),
(
    '22222222-2222-2222-2222-222222222205',
    'The Psychology of Money',
    'psychology-of-money-morgan-housel',
    'Morgan Housel',
    'Timeless lessons on wealth, greed, and happiness. Doing well with money isn''t necessarily about what you know. It''s about how you behave.',
    'Timeless lessons on wealth, greed, and happiness.',
    '11111111-1111-1111-1111-111111111103',
    1800.00, 1550.00, 28, 'NAM-SH-002', FALSE, TRUE, TRUE, 'published',
    '978-0857197689', 256, 'English', 'Paperback', 'Harriman House'
),
(
    '22222222-2222-2222-2222-222222222206',
    'Jannat Kay Pattay',
    'jannat-kay-pattay-nimra-ahmed',
    'Nimra Ahmed',
    'A thrilling saga revolving around Haya Suleman''s struggle between worldly desires and spiritual awakening against the rich historical backdrop of Turkey.',
    'A gripping novel set in Turkey delving into modesty, struggle, and conviction.',
    '11111111-1111-1111-1111-111111111101',
    2500.00, 2150.00, 40, 'NAM-URD-003', TRUE, FALSE, FALSE, 'published',
    '978-9696620310', 720, 'Urdu', 'Hardcover', 'Ilm-o-Irfan Publishers'
),
(
    '22222222-2222-2222-2222-222222222207',
    'Reclaim Your Heart',
    'reclaim-your-heart-yasmin-mogahed',
    'Yasmin Mogahed',
    'A manual on how to protect your most prized possession—the heart—from this fleeting world and find eternal peace in Divine connection.',
    'A guide on freeing oneself from this fleeting life and finding peace.',
    '11111111-1111-1111-1111-111111111102',
    2000.00, 1750.00, 22, 'NAM-ISL-002', FALSE, FALSE, TRUE, 'published',
    '978-0990387787', 302, 'English', 'Paperback', 'FB Publishing'
),
(
    '22222222-2222-2222-2222-222222222208',
    'The Kite Runner',
    'the-kite-runner-khaled-hosseini',
    'Khaled Hosseini',
    'The unforgettable, heartbreaking story of the unlikely friendship between a wealthy boy and the son of his father''s servant in Afghanistan.',
    'An unforgettable, heartbreaking story of friendship and redemption.',
    '11111111-1111-1111-1111-111111111104',
    1750.00, 1450.00, 19, 'NAM-FIC-001', FALSE, TRUE, FALSE, 'published',
    '978-1594631931', 400, 'English', 'Paperback', 'Riverhead Books'
),
(
    '22222222-2222-2222-2222-222222222209',
    'Clean Code',
    'clean-code-robert-martin',
    'Robert C. Martin',
    'A handbook of agile software craftsmanship. Even bad code can function. But if code isn''t clean, it can bring a development organization to its knees.',
    'A handbook of agile software craftsmanship for software engineers.',
    '11111111-1111-1111-1111-111111111105',
    3400.00, 2850.00, 15, 'NAM-ACA-001', FALSE, FALSE, FALSE, 'published',
    '978-0132350884', 464, 'English', 'Paperback', 'Prentice Hall'
),
(
    '22222222-2222-2222-2222-222222222210',
    'Sapiens: A Brief History of Humankind',
    'sapiens-yuval-noah-harari',
    'Yuval Noah Harari',
    '100,000 years ago, at least six human species inhabited the earth. Today there is just one. Us. How did our species succeed in the battle for dominance?',
    'A provocative exploration of how Homo sapiens came to rule the world.',
    '11111111-1111-1111-1111-111111111106',
    2350.00, 1950.00, 25, 'NAM-HIS-001', FALSE, TRUE, FALSE, 'published',
    '978-0062316097', 464, 'English', 'Paperback', 'Harper'
)
ON CONFLICT (slug) DO UPDATE 
SET sale_price = EXCLUDED.sale_price, stock_quantity = EXCLUDED.stock_quantity;

INSERT INTO public.product_images (product_id, image_url, alt_text, is_primary)
VALUES
    ('22222222-2222-2222-2222-222222222201', 'https://images.unsplash.com/photo-1544947950-fa07a98d237f?auto=format&fit=crop&q=80&w=600', 'Namal by Nimra Ahmed Book Cover', TRUE),
    ('22222222-2222-2222-2222-222222222202', 'https://images.unsplash.com/photo-1512820790803-83ca734da794?auto=format&fit=crop&q=80&w=600', 'Peer-e-Kamil Book Cover', TRUE),
    ('22222222-2222-2222-2222-222222222203', 'https://images.unsplash.com/photo-1589829085413-56de8ae18c73?auto=format&fit=crop&q=80&w=600', 'Atomic Habits Book Cover', TRUE),
    ('22222222-2222-2222-2222-222222222204', 'https://images.unsplash.com/photo-1592496431122-2349e0fbc666?auto=format&fit=crop&q=80&w=600', 'The Sealed Nectar Book Cover', TRUE),
    ('22222222-2222-2222-2222-222222222205', 'https://images.unsplash.com/photo-1590069261209-f8e9b8642343?auto=format&fit=crop&q=80&w=600', 'Psychology of Money Book Cover', TRUE),
    ('22222222-2222-2222-2222-222222222206', 'https://images.unsplash.com/photo-1532012164546-f432f2e3777f?auto=format&fit=crop&q=80&w=600', 'Jannat Kay Pattay Book Cover', TRUE),
    ('22222222-2222-2222-2222-222222222207', 'https://images.unsplash.com/photo-1497633762265-9d179a990aa6?auto=format&fit=crop&q=80&w=600', 'Reclaim Your Heart Book Cover', TRUE),
    ('22222222-2222-2222-2222-222222222208', 'https://images.unsplash.com/photo-1543002588-bfa74002ed7e?auto=format&fit=crop&q=80&w=600', 'The Kite Runner Book Cover', TRUE),
    ('22222222-2222-2222-2222-222222222209', 'https://images.unsplash.com/photo-1517694712202-14dd9538aa97?auto=format&fit=crop&q=80&w=600', 'Clean Code Book Cover', TRUE),
    ('22222222-2222-2222-2222-222222222210', 'https://images.unsplash.com/photo-1461360370896-922624d12aa1?auto=format&fit=crop&q=80&w=600', 'Sapiens Book Cover', TRUE)
ON CONFLICT DO NOTHING;

INSERT INTO public.coupons (code, discount_type, discount_value, min_order_amount, is_active)
VALUES
    ('NAMAL10', 'percentage', 10.00, 0.00, TRUE),
    ('WELCOME', 'fixed', 200.00, 1000.00, TRUE),
    ('FREESHIP', 'fixed', 250.00, 1500.00, TRUE)
ON CONFLICT (code) DO NOTHING;

INSERT INTO public.shipping_rules (name, city_or_region, standard_fee, free_shipping_threshold, estimated_days)
VALUES
    ('Nationwide Standard', 'All', 250.00, 2999.00, '2-4 business days'),
    ('Lahore Express City', 'Lahore', 150.00, 2499.00, '1-2 business days'),
    ('Karachi City Express', 'Karachi', 200.00, 2499.00, '2-3 business days'),
    ('Islamabad & Rawalpindi', 'Islamabad', 200.00, 2499.00, '2-3 business days')
ON CONFLICT DO NOTHING;

INSERT INTO public.site_settings (key, value, description)
VALUES
    (
        'store_info', 
        jsonb_build_object(
            'store_name', 'NAMAL BOOK STORE',
            'tagline', 'Where Every Book Begins a New Journey.',
            'phone', '+92 (300) 123-4567',
            'email', 'orders@namalbookstore.pk',
            'address', 'Gulberg III, Main Boulevard, Lahore, Pakistan',
            'currency', 'PKR',
            'currency_symbol', 'Rs. '
        ),
        'Core contact information and brand identity.'
    ),
    (
        'announcements',
        jsonb_build_object(
            'enabled', true,
            'text', 'Complimentary Nationwide Delivery on orders over Rs. 2,999 • Code: NAMAL10',
            'coupon_highlight', 'NAMAL10'
        ),
        'Header announcement bar banner settings.'
    ),
    (
        'payment_methods',
        jsonb_build_object(
            'cod_enabled', true,
            'jazzcash_enabled', true,
            'easypaisa_enabled', true,
            'bank_transfer_enabled', true,
            'bank_title', 'Namal Books Merchant Account',
            'bank_account_number', '0102-0102938475',
            'bank_name', 'Meezan Bank Ltd'
        ),
        'Supported payment channels and bank account details.'
    )
ON CONFLICT (key) DO UPDATE 
SET value = EXCLUDED.value, updated_at = NOW();

INSERT INTO public.banners (title, subtitle, link_url, image_url, position, display_order)
VALUES
    (
        'Where Every Book Begins a New Journey.',
        'Explore timeless Urdu literature, Islamic works, and world bestsellers.',
        '/shop.html',
        'https://images.unsplash.com/photo-1544947950-fa07a98d237f?auto=format&fit=crop&q=80&w=1200',
        'home_hero',
        1
    ),
    (
        'The Complete Nimra Ahmed & Umera Ahmed Collection',
        'Deluxe original hardcover editions with nationwide express delivery.',
        '/shop.html?category=urdu-literature',
        'https://images.unsplash.com/photo-1507842229451-79b1be88688e?auto=format&fit=crop&q=80&w=1200',
        'seasonal_featured',
        2
    )
ON CONFLICT DO NOTHING;

-- ============================================================================
-- STORAGE BUCKETS SETUP (Public for Book Covers and Banners)
-- ============================================================================
INSERT INTO storage.buckets (id, name, public) 
VALUES 
    ('book-covers', 'book-covers', TRUE),
    ('banners', 'banners', TRUE)
ON CONFLICT (id) DO NOTHING;

CREATE POLICY "Public Read Access for Book Covers"
    ON storage.objects FOR SELECT
    USING (bucket_id IN ('book-covers', 'banners'));

CREATE POLICY "Admin Upload Access for Storage"
    ON storage.objects FOR INSERT
    WITH CHECK (bucket_id IN ('book-covers', 'banners') AND (auth.role() = 'service_role' OR public.is_admin()));

CREATE POLICY "Admin Delete Access for Storage"
    ON storage.objects FOR DELETE
    USING (bucket_id IN ('book-covers', 'banners') AND (auth.role() = 'service_role' OR public.is_admin()));

-- ============================================================================
-- HELPER: HOW TO ASSIGN YOUR FIRST SUPER ADMIN
-- Run this in SQL Editor after signing up a user in Supabase Authentication:
--
-- INSERT INTO public.admin_roles (user_id, role)
-- VALUES ('<YOUR-AUTH-USER-UUID>', 'super_admin')
-- ON CONFLICT (user_id) DO UPDATE SET role = 'super_admin';
-- ============================================================================


-- ============================================================================
-- INITIAL SAMPLE PRODUCTS (Raja Gidh, Halim Both Parts, Bismil Both Parts)
-- ============================================================================
INSERT INTO public.categories (id, name, slug, description, icon, display_order)
VALUES 
    ('11111111-1111-1111-1111-111111111107', 'Novel Sets', 'novel-sets', 'Complete 2-part and multi-volume collector edition novel sets.', 'bi-collection', 7)
ON CONFLICT (slug) DO UPDATE 
SET name = EXCLUDED.name, description = EXCLUDED.description;

INSERT INTO public.products (
    id, title, slug, author, description, short_description, category_id,
    original_price, sale_price, stock_quantity, sku, featured, bestseller,
    new_arrival, published_status, isbn, pages, language, book_format, publisher
)
VALUES
(
    '22222222-2222-2222-2222-222222222211',
    'Raja Gidh',
    'raja-gidh',
    'Bano Qudsia',
    'Raja Gidh (The Vulture King) is a timeless philosophical Urdu masterpiece written by Bano Qudsia. The novel explores the profound concept of "Halal" and "Haram" in human psychology, society, and relationships, drawing startling parallels between human greed and the scavenger nature of vultures. A cornerstone of modern Urdu literature that continues to provoke thought and introspection across generations.',
    'A foundational philosophical masterpiece on human psychology, morality, and desire.',
    '11111111-1111-1111-1111-111111111101',
    950.00, 850.00, 30, 'NAM-URD-011', TRUE, TRUE, FALSE, 'published',
    '978-9693500219', 544, 'Urdu', 'Hardcover', 'Sang-e-Meel Publications'
),
(
    '22222222-2222-2222-2222-222222222212',
    'Halim (Both Parts)',
    'halim-both-parts',
    'Nimra Ahmed',
    'Halim (The Dreamer) by Nimra Ahmed is an extraordinary socio-political science-fiction thriller spanning two deluxe hardcover volumes. Follow the high-stakes journey of Taliya Murad, an astute female politician and time-traveler caught between historical intrigue, courtroom rivalries, and Malaysian conspiracies. A unique masterpiece combining suspense, legal drama, and deep psychological realism.',
    'Complete 2-Volume deluxe edition of the iconic time-travel political thriller.',
    '11111111-1111-1111-1111-111111111107',
    2600.00, 2200.00, 25, 'NAM-SET-012', TRUE, TRUE, TRUE, 'published',
    '978-9696620800', 1420, 'Urdu', 'Deluxe 2-Volume Hardcover Set', 'Ilm-o-Irfan Publishers'
),
(
    '22222222-2222-2222-2222-222222222213',
    'Bismil (Both Parts)',
    'bismil-both-parts',
    'Farhat Ishtiaq',
    'Bismil (Complete in 2 Volumes) is an intense and acclaimed novel examining ambition, social classes, emotional manipulation, and justice. A gripping family drama and psychological conflict that explores how relentless pursuit of power and material success tests the boundaries of morality and human relationships.',
    'Complete 2-volume edition of the compelling family and psychological drama.',
    '11111111-1111-1111-1111-111111111107',
    2500.00, 2200.00, 20, 'NAM-SET-013', TRUE, FALSE, TRUE, 'published',
    '978-9696620915', 1120, 'Urdu', 'Deluxe 2-Volume Hardcover Set', 'Ilm-o-Irfan Publishers'
)
ON CONFLICT (slug) DO UPDATE 
SET sale_price = EXCLUDED.sale_price, 
    original_price = EXCLUDED.original_price,
    stock_quantity = EXCLUDED.stock_quantity,
    title = EXCLUDED.title,
    author = EXCLUDED.author,
    description = EXCLUDED.description;

INSERT INTO public.product_images (product_id, image_url, alt_text, is_primary, display_order)
VALUES
    ('22222222-2222-2222-2222-222222222211', 'https://images.unsplash.com/photo-1544947950-fa07a98d237f?auto=format&fit=crop&q=80&w=800', 'Raja Gidh by Bano Qudsia - Front Deluxe Cover', TRUE, 1),
    ('22222222-2222-2222-2222-222222222211', 'https://images.unsplash.com/photo-1512820790803-83ca734da794?auto=format&fit=crop&q=80&w=800', 'Raja Gidh by Bano Qudsia - Spine & Hardcover Binding', FALSE, 2),
    ('22222222-2222-2222-2222-222222222211', 'https://images.unsplash.com/photo-1497633762265-9d179a990aa6?auto=format&fit=crop&q=80&w=800', 'Raja Gidh by Bano Qudsia - Interior Typography & Paper Quality', FALSE, 3),

    ('22222222-2222-2222-2222-222222222212', 'https://images.unsplash.com/photo-1544947950-fa07a98d237f?auto=format&fit=crop&q=80&w=800', 'Halim Both Parts by Nimra Ahmed - Complete Box Set Cover', TRUE, 1),
    ('22222222-2222-2222-2222-222222222212', 'https://images.unsplash.com/photo-1532012164546-f432f2e3777f?auto=format&fit=crop&q=80&w=800', 'Halim Part 1 and Part 2 - Twin Volume Set', FALSE, 2),
    ('22222222-2222-2222-2222-222222222212', 'https://images.unsplash.com/photo-1507842229451-79b1be88688e?auto=format&fit=crop&q=80&w=800', 'Halim Deluxe Packaging & Embossed Gold Foil Title', FALSE, 3),

    ('22222222-2222-2222-2222-222222222213', 'https://images.unsplash.com/photo-1512820790803-83ca734da794?auto=format&fit=crop&q=80&w=800', 'Bismil Both Parts - Deluxe 2-Volume Edition', TRUE, 1),
    ('22222222-2222-2222-2222-222222222213', 'https://images.unsplash.com/photo-1476275466078-4007374efbbe?auto=format&fit=crop&q=80&w=800', 'Bismil Part 1 and Part 2 - Spines and Bookmark Ribbons', FALSE, 2),
    ('22222222-2222-2222-2222-222222222213', 'https://images.unsplash.com/photo-1495446815901-a7297e633e8d?auto=format&fit=crop&q=80&w=800', 'Bismil by Farhat Ishtiaq - First Page & Preface View', FALSE, 3)
ON CONFLICT DO NOTHING;

INSERT INTO public.reviews (product_id, reviewer_name, reviewer_city, rating, comment, is_verified_purchase, status)
VALUES
    (
        '22222222-2222-2222-2222-222222222211',
        'Zainab Malik',
        'Lahore',
        5,
        'Raja Gidh is an absolute masterpiece. Bano Qudsia''s philosophy on Halal and Haram relationships transformed the way I think. The hardcover edition from Namal Book Store is pristine and original.',
        TRUE,
        'approved'
    ),
    (
        '22222222-2222-2222-2222-222222222211',
        'Dr. Ahsan Tariq',
        'Islamabad',
        5,
        'Every Pakistani intellectual must read this at least once in their lifetime. Fast delivery and book was securely wrapped in bubble film.',
        TRUE,
        'approved'
    ),
    (
        '22222222-2222-2222-2222-222222222212',
        'Ayesha Siddiqui',
        'Karachi',
        5,
        'Halim is undoubtedly Nimra Ahmed''s most ambitious book. The time-travel elements paired with legal conspiracies keep you on the edge of your seat. Having both volumes in one set at Rs. 2,200 is fantastic value!',
        TRUE,
        'approved'
    ),
    (
        '22222222-2222-2222-2222-222222222212',
        'Hamza Farooq',
        'Faisalabad',
        5,
        'Delivered in 2 days via TCS. Beautiful cover design and crystal clear Urdu typography. 10/10 service from Namal.',
        TRUE,
        'approved'
    ),
    (
        '22222222-2222-2222-2222-222222222213',
        'Marium Khan',
        'Rawalpindi',
        5,
        'Farhat Ishtiaq never fails to deliver profound emotional depth. Bismil kept me awake until 3 AM. A beautifully bound 2-part set.',
        TRUE,
        'approved'
    )
ON CONFLICT DO NOTHING;
