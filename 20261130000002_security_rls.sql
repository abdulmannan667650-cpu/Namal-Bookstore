-- ============================================================================
-- NAMAL BOOK STORE - ROW LEVEL SECURITY (RLS) & ACCESS CONTROL MIGRATION
-- Target Platform: Supabase PostgreSQL
-- ============================================================================

-- ============================================================================
-- 1. SECURE ADMIN VERIFICATION FUNCTIONS (SECURITY DEFINER)
-- ============================================================================
-- Function to check if authenticated caller is an admin
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 
        FROM public.admin_roles
        WHERE user_id = auth.uid()
          AND role IN ('super_admin', 'store_manager', 'fulfillment')
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER STABLE;

-- Function to check if authenticated caller is a super admin
CREATE OR REPLACE FUNCTION public.is_super_admin()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 
        FROM public.admin_roles
        WHERE user_id = auth.uid()
          AND role = 'super_admin'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER STABLE;

-- ============================================================================
-- 2. ENABLE ROW LEVEL SECURITY ON ALL TABLES
-- ============================================================================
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

-- ============================================================================
-- 3. POLICIES: ADMIN ROLES
-- Rule: Never allow public users to view or grant themselves admin privileges.
-- Only Super Admins can manage the admin_roles table.
-- ============================================================================
CREATE POLICY "Admins can view their own role"
    ON public.admin_roles
    FOR SELECT
    USING (auth.uid() = user_id OR public.is_super_admin());

CREATE POLICY "Only super admins can insert admin roles"
    ON public.admin_roles
    FOR INSERT
    WITH CHECK (public.is_super_admin());

CREATE POLICY "Only super admins can update admin roles"
    ON public.admin_roles
    FOR UPDATE
    USING (public.is_super_admin());

CREATE POLICY "Only super admins can delete admin roles"
    ON public.admin_roles
    FOR DELETE
    USING (public.is_super_admin());

-- ============================================================================
-- 4. POLICIES: PROFILES
-- ============================================================================
CREATE POLICY "Users can read own profile or admin can read all"
    ON public.profiles
    FOR SELECT
    USING (auth.uid() = id OR public.is_admin());

CREATE POLICY "Users can update own profile"
    ON public.profiles
    FOR UPDATE
    USING (auth.uid() = id OR public.is_admin())
    WITH CHECK (auth.uid() = id OR public.is_admin());

CREATE POLICY "Users can insert own profile"
    ON public.profiles
    FOR INSERT
    WITH CHECK (auth.uid() = id OR public.is_admin());

-- ============================================================================
-- 5. POLICIES: CATEGORIES
-- ============================================================================
CREATE POLICY "Public can view active categories"
    ON public.categories
    FOR SELECT
    USING (is_active = TRUE OR public.is_admin());

CREATE POLICY "Only admins can insert categories"
    ON public.categories
    FOR INSERT
    WITH CHECK (public.is_admin());

CREATE POLICY "Only admins can update categories"
    ON public.categories
    FOR UPDATE
    USING (public.is_admin());

CREATE POLICY "Only admins can delete categories"
    ON public.categories
    FOR DELETE
    USING (public.is_admin());

-- ============================================================================
-- 6. POLICIES: PRODUCTS & PRODUCT IMAGES
-- ============================================================================
CREATE POLICY "Public can view published products"
    ON public.products
    FOR SELECT
    USING (published_status = 'published' OR public.is_admin());

CREATE POLICY "Only admins can insert products"
    ON public.products
    FOR INSERT
    WITH CHECK (public.is_admin());

CREATE POLICY "Only admins can update products"
    ON public.products
    FOR UPDATE
    USING (public.is_admin());

CREATE POLICY "Only admins can delete products"
    ON public.products
    FOR DELETE
    USING (public.is_admin());

-- Product Images
CREATE POLICY "Public can view product images"
    ON public.product_images
    FOR SELECT
    USING (TRUE);

CREATE POLICY "Only admins can manage product images"
    ON public.product_images
    FOR ALL
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

-- ============================================================================
-- 7. POLICIES: ORDERS & ORDER ITEMS
-- Rule: Customers must NEVER be able to read other customers' private orders.
-- ============================================================================
CREATE POLICY "Customers can only view their own orders; admins can view all"
    ON public.orders
    FOR SELECT
    USING (
        (auth.uid() IS NOT NULL AND customer_id = auth.uid())
        OR public.is_admin()
    );

CREATE POLICY "Anyone can create orders during checkout"
    ON public.orders
    FOR INSERT
    WITH CHECK (
        -- If customer is logged in, ensure customer_id matches authenticated uid
        (auth.uid() IS NULL OR customer_id IS NULL OR customer_id = auth.uid())
    );

CREATE POLICY "Only admins can update orders status and tracking"
    ON public.orders
    FOR UPDATE
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

CREATE POLICY "Only super admins can delete orders"
    ON public.orders
    FOR DELETE
    USING (public.is_super_admin());

-- Order Items
CREATE POLICY "Customers can view items of their own orders; admins can view all"
    ON public.order_items
    FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM public.orders o
            WHERE o.id = order_items.order_id
              AND ((auth.uid() IS NOT NULL AND o.customer_id = auth.uid()) OR public.is_admin())
        )
    );

CREATE POLICY "Order items can be inserted during order placement"
    ON public.order_items
    FOR INSERT
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.orders o
            WHERE o.id = order_items.order_id
              AND (o.customer_id IS NULL OR o.customer_id = auth.uid() OR public.is_admin())
        )
    );

CREATE POLICY "Only admins can update order items"
    ON public.order_items
    FOR UPDATE
    USING (public.is_admin());

CREATE POLICY "Only admins can delete order items"
    ON public.order_items
    FOR DELETE
    USING (public.is_admin());

-- ============================================================================
-- 8. POLICIES: COUPONS
-- ============================================================================
CREATE POLICY "Public can view active coupons for checkout verification"
    ON public.coupons
    FOR SELECT
    USING (is_active = TRUE OR public.is_admin());

CREATE POLICY "Only admins can manage coupons"
    ON public.coupons
    FOR ALL
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

-- ============================================================================
-- 9. POLICIES: REVIEWS
-- ============================================================================
CREATE POLICY "Public can view approved reviews"
    ON public.reviews
    FOR SELECT
    USING (status = 'approved' OR auth.uid() = user_id OR public.is_admin());

CREATE POLICY "Authenticated users or guests can submit reviews"
    ON public.reviews
    FOR INSERT
    WITH CHECK (auth.uid() IS NULL OR user_id = auth.uid());

CREATE POLICY "Admins can update review status"
    ON public.reviews
    FOR UPDATE
    USING (public.is_admin());

CREATE POLICY "Admins can delete reviews"
    ON public.reviews
    FOR DELETE
    USING (public.is_admin());

-- ============================================================================
-- 10. POLICIES: BANNERS, BUNDLES, SHIPPING RULES, SITE SETTINGS
-- ============================================================================
-- Banners
CREATE POLICY "Public can view active banners"
    ON public.banners FOR SELECT
    USING (is_active = TRUE OR public.is_admin());
CREATE POLICY "Only admins can manage banners"
    ON public.banners FOR ALL
    USING (public.is_admin()) WITH CHECK (public.is_admin());

-- Bundles & Items
CREATE POLICY "Public can view active bundles"
    ON public.bundles FOR SELECT
    USING (is_active = TRUE OR public.is_admin());
CREATE POLICY "Only admins can manage bundles"
    ON public.bundles FOR ALL
    USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "Public can view bundle items"
    ON public.bundle_items FOR SELECT USING (TRUE);
CREATE POLICY "Only admins can manage bundle items"
    ON public.bundle_items FOR ALL
    USING (public.is_admin()) WITH CHECK (public.is_admin());

-- Shipping Rules
CREATE POLICY "Public can view active shipping rules"
    ON public.shipping_rules FOR SELECT
    USING (is_active = TRUE OR public.is_admin());
CREATE POLICY "Only admins can manage shipping rules"
    ON public.shipping_rules FOR ALL
    USING (public.is_admin()) WITH CHECK (public.is_admin());

-- Site Settings
CREATE POLICY "Public can read site settings"
    ON public.site_settings FOR SELECT USING (TRUE);
CREATE POLICY "Only admins can update site settings"
    ON public.site_settings FOR ALL
    USING (public.is_admin()) WITH CHECK (public.is_admin());

-- ============================================================================
-- 11. SECURE GUEST ORDER TRACKING FUNCTION (SECURITY DEFINER)
-- Allows a guest customer to check their order status without exposing table
-- ============================================================================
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
          -- Exact match or normalized matching
          o.phone = p_phone 
          OR REPLACE(REPLACE(o.phone, '-', ''), ' ', '') = REPLACE(REPLACE(p_phone, '-', ''), ' ', '')
      );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER STABLE;
