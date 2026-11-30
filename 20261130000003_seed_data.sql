-- ============================================================================
-- NAMAL BOOK STORE - SEED DATA MIGRATION
-- Initial Categories, Products, Coupons, Shipping Rules, Settings & Banners
-- ============================================================================

-- ============================================================================
-- 1. SEED CATEGORIES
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

-- ============================================================================
-- 2. SEED PRODUCTS
-- ============================================================================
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

-- ============================================================================
-- 3. SEED PRODUCT PRIMARY IMAGES
-- ============================================================================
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

-- ============================================================================
-- 4. SEED COUPONS
-- ============================================================================
INSERT INTO public.coupons (code, discount_type, discount_value, min_order_amount, is_active)
VALUES
    ('NAMAL10', 'percentage', 10.00, 0.00, TRUE),
    ('WELCOME', 'fixed', 200.00, 1000.00, TRUE),
    ('FREESHIP', 'fixed', 250.00, 1500.00, TRUE)
ON CONFLICT (code) DO NOTHING;

-- ============================================================================
-- 5. SEED SHIPPING RULES
-- ============================================================================
INSERT INTO public.shipping_rules (name, city_or_region, standard_fee, free_shipping_threshold, estimated_days)
VALUES
    ('Nationwide Standard', 'All', 250.00, 2999.00, '2-4 business days'),
    ('Lahore Express City', 'Lahore', 150.00, 2499.00, '1-2 business days'),
    ('Karachi City Express', 'Karachi', 200.00, 2499.00, '2-3 business days'),
    ('Islamabad & Rawalpindi', 'Islamabad', 200.00, 2499.00, '2-3 business days')
ON CONFLICT DO NOTHING;

-- ============================================================================
-- 6. SEED SITE SETTINGS
-- ============================================================================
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

-- ============================================================================
-- 7. SEED BANNERS
-- ============================================================================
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
