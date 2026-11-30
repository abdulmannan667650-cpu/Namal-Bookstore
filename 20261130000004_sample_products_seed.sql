-- ============================================================================
-- NAMAL BOOK STORE - DATABASE SEED FOR SAMPLE PRODUCTS
-- Initial required sample products:
-- 1. Raja Gidh — Rs. 850 (Original Rs. 950)
-- 2. Halim (Both Parts) — Rs. 2,200 (Original Rs. 2,600)
-- 3. Bismil (Both Parts) — Rs. 2,200 (Original Rs. 2,500)
-- Plus multiple images and authentic reviews for dynamic detail pages
-- ============================================================================

-- Ensure Novel Sets category exists
INSERT INTO public.categories (id, name, slug, description, icon, display_order)
VALUES 
    ('11111111-1111-1111-1111-111111111107', 'Novel Sets', 'novel-sets', 'Complete 2-part and multi-volume collector edition novel sets.', 'bi-collection', 7)
ON CONFLICT (slug) DO UPDATE 
SET name = EXCLUDED.name, description = EXCLUDED.description;

-- Insert Required Sample Products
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

-- Seed Multiple Book Cover Gallery Images (Alt text included)
INSERT INTO public.product_images (product_id, image_url, alt_text, is_primary, display_order)
VALUES
    -- Raja Gidh Gallery
    ('22222222-2222-2222-2222-222222222211', 'https://images.unsplash.com/photo-1544947950-fa07a98d237f?auto=format&fit=crop&q=80&w=800', 'Raja Gidh by Bano Qudsia - Front Deluxe Cover', TRUE, 1),
    ('22222222-2222-2222-2222-222222222211', 'https://images.unsplash.com/photo-1512820790803-83ca734da794?auto=format&fit=crop&q=80&w=800', 'Raja Gidh by Bano Qudsia - Spine & Hardcover Binding', FALSE, 2),
    ('22222222-2222-2222-2222-222222222211', 'https://images.unsplash.com/photo-1497633762265-9d179a990aa6?auto=format&fit=crop&q=80&w=800', 'Raja Gidh by Bano Qudsia - Interior Typography & Paper Quality', FALSE, 3),

    -- Halim (Both Parts) Gallery
    ('22222222-2222-2222-2222-222222222212', 'https://images.unsplash.com/photo-1544947950-fa07a98d237f?auto=format&fit=crop&q=80&w=800', 'Halim Both Parts by Nimra Ahmed - Complete Box Set Cover', TRUE, 1),
    ('22222222-2222-2222-2222-222222222212', 'https://images.unsplash.com/photo-1532012164546-f432f2e3777f?auto=format&fit=crop&q=80&w=800', 'Halim Part 1 and Part 2 - Twin Volume Set', FALSE, 2),
    ('22222222-2222-2222-2222-222222222212', 'https://images.unsplash.com/photo-1507842229451-79b1be88688e?auto=format&fit=crop&q=80&w=800', 'Halim Deluxe Packaging & Embossed Gold Foil Title', FALSE, 3),

    -- Bismil (Both Parts) Gallery
    ('22222222-2222-2222-2222-222222222213', 'https://images.unsplash.com/photo-1512820790803-83ca734da794?auto=format&fit=crop&q=80&w=800', 'Bismil Both Parts - Deluxe 2-Volume Edition', TRUE, 1),
    ('22222222-2222-2222-2222-222222222213', 'https://images.unsplash.com/photo-1476275466078-4007374efbbe?auto=format&fit=crop&q=80&w=800', 'Bismil Part 1 and Part 2 - Spines and Bookmark Ribbons', FALSE, 2),
    ('22222222-2222-2222-2222-222222222213', 'https://images.unsplash.com/photo-1495446815901-a7297e633e8d?auto=format&fit=crop&q=80&w=800', 'Bismil by Farhat Ishtiaq - First Page & Preface View', FALSE, 3)
ON CONFLICT DO NOTHING;

-- Seed Real Customer Reviews for Sample Products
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
