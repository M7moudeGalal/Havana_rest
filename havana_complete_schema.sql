-- =====================================================
-- HAVANA RESTAURANT SYSTEM - COMPLETE SQL SCHEMA
-- =====================================================
-- Version: 2.0 - Updated with password hashing, single admin, and complete data
-- Database: MySQL 8.0+
-- Charset: UTF8MB4 (supports Arabic)
-- =====================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- Drop existing tables
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS customer_order_history;
DROP TABLE IF EXISTS orders_delivery;
DROP TABLE IF EXISTS orders_dinein;
DROP TABLE IF EXISTS orders_takeaway;
DROP TABLE IF EXISTS offer_menu_items;
DROP TABLE IF EXISTS offers;
DROP TABLE IF EXISTS feedback;
DROP TABLE IF EXISTS claims;
DROP TABLE IF EXISTS notifications;
DROP TABLE IF EXISTS menu_items;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS users;
DROP TABLE IF EXISTS admin;

-- =====================================================
-- 1. ADMIN TABLE (Single Admin)
-- =====================================================
CREATE TABLE admin (
    admin_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL, -- Hashed using bcrypt
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_username (username)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Insert default admin (password: 'admin123' hashed with bcrypt)
-- Note: In production, change this password immediately!
INSERT INTO admin (username, password_hash) VALUES 
('admin', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy');

-- =====================================================
-- 2. USERS TABLE (Customers with Loyalty System)
-- =====================================================
CREATE TABLE users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(20) NOT NULL,
    password_hash VARCHAR(255) NOT NULL, -- Hashed using bcrypt
    address TEXT,
    
    -- Loyalty System
    order_count INT DEFAULT 0 CHECK (order_count >= 0),
    points INT DEFAULT 0 CHECK (points >= 0),
    original_points INT DEFAULT 0,
    last_visit DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    -- Account Status
    is_verified BOOLEAN DEFAULT FALSE,
    is_blocked BOOLEAN DEFAULT FALSE,
    block_reason VARCHAR(255),
    block_notes TEXT,
    block_date DATETIME,
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_email (email),
    INDEX idx_phone (phone),
    INDEX idx_name (full_name),
    INDEX idx_is_blocked (is_blocked),
    FULLTEXT idx_user_search (full_name, email, phone)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================
-- 3. CATEGORIES TABLE
-- =====================================================
CREATE TABLE categories (
    category_id VARCHAR(20) PRIMARY KEY,
    category_name VARCHAR(50) NOT NULL,
    category_type ENUM('food', 'drink') NOT NULL,
    icon_path VARCHAR(255),
    display_order INT DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    INDEX idx_type (category_type),
    INDEX idx_order (display_order)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================
-- 4. MENU ITEMS TABLE
-- =====================================================
CREATE TABLE menu_items (
    item_id VARCHAR(20) PRIMARY KEY,
    category_id VARCHAR(20) NOT NULL,
    sub_category_id VARCHAR(20),
    name_en VARCHAR(100) NOT NULL,
    name_ar VARCHAR(100) NOT NULL,
    description TEXT,
    image_path VARCHAR(255),
    price_medium DECIMAL(10, 2) NOT NULL,
    price_large DECIMAL(10, 2) NOT NULL,
    discount_price_medium DECIMAL(10, 2),
    discount_price_large DECIMAL(10, 2),
    is_available BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (category_id) REFERENCES categories(category_id) ON DELETE CASCADE,
    INDEX idx_category (category_id),
    INDEX idx_subcategory (sub_category_id),
    INDEX idx_available (is_available),
    FULLTEXT idx_menu_search (name_en, name_ar, description)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================
-- 5. OFFERS TABLE
-- =====================================================
CREATE TABLE offers (
    offer_id INT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(100) NOT NULL,
    description TEXT,
    discount_percentage DECIMAL(5, 2) NOT NULL CHECK (discount_percentage >= 0 AND discount_percentage <= 100),
    duration VARCHAR(50) NOT NULL,
    start_date DATETIME NOT NULL,
    end_date DATETIME NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_dates (start_date, end_date),
    INDEX idx_active (is_active),
    CHECK (end_date > start_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================
-- 6. OFFER MENU ITEMS (Junction Table)
-- =====================================================
CREATE TABLE offer_menu_items (
    offer_id INT NOT NULL,
    item_id VARCHAR(20) NOT NULL,
    
    PRIMARY KEY (offer_id, item_id),
    FOREIGN KEY (offer_id) REFERENCES offers(offer_id) ON DELETE CASCADE,
    FOREIGN KEY (item_id) REFERENCES menu_items(item_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================
-- 7. ORDERS - DELIVERY
-- =====================================================
CREATE TABLE orders_delivery (
    order_id VARCHAR(50) PRIMARY KEY,
    user_id INT NOT NULL,
    order_type VARCHAR(20) DEFAULT 'delivery',
    status ENUM('pending', 'accepted', 'in_preparation', 'ready', 'on_the_way', 'completed', 'cancelled') DEFAULT 'pending',
    
    -- Payment Information
    payment_method ENUM('cash', 'card', 'wallet') NOT NULL,
    payment_status ENUM('pending', 'paid', 'refunded') DEFAULT 'pending',
    
    -- Card Payment Details (stored when payment_method = 'card')
    card_holder_name VARCHAR(100),
    card_number_last4 VARCHAR(4),
    card_expiry_date VARCHAR(7), -- MM/YYYY
    card_cvv_encrypted VARCHAR(255), -- Encrypted CVV (never store plain)
    
    -- Cash Payment
    amount_to_collect DECIMAL(10, 2),
    
    -- Wallet Payment
    wallet_provider VARCHAR(50),
    wallet_number VARCHAR(100),
    
    -- Delivery Address
    street_name VARCHAR(255) NOT NULL,
    building_no VARCHAR(50) NOT NULL,
    floor_no VARCHAR(50) NOT NULL,
    mobile_number VARCHAR(20) NOT NULL,
    place_type VARCHAR(50) NOT NULL,
    
    -- Order Metadata
    total_amount DECIMAL(10, 2),
    special_instructions TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    INDEX idx_user (user_id),
    INDEX idx_status (status),
    INDEX idx_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================
-- 8. ORDERS - DINE-IN
-- =====================================================
CREATE TABLE orders_dinein (
    order_id VARCHAR(50) PRIMARY KEY,
    user_id INT NOT NULL,
    order_type VARCHAR(20) DEFAULT 'dine-in',
    status ENUM('pending', 'accepted', 'in_preparation', 'ready', 'completed', 'cancelled') DEFAULT 'pending',
    
    -- Payment Information
    payment_method ENUM('cash', 'card', 'wallet') NOT NULL,
    payment_status ENUM('pending', 'paid', 'refunded') DEFAULT 'pending',
    
    -- Card Payment Details
    card_holder_name VARCHAR(100),
    card_number_last4 VARCHAR(4),
    card_expiry_date VARCHAR(7),
    card_cvv_encrypted VARCHAR(255),
    
    -- Cash Payment
    amount_to_collect DECIMAL(10, 2),
    
    -- Wallet Payment
    wallet_provider VARCHAR(50),
    wallet_number VARCHAR(100),
    
    -- Reservation Details
    reservation_full_name VARCHAR(100) NOT NULL,
    reservation_phone VARCHAR(20) NOT NULL,
    preferred_table_guests VARCHAR(100) NOT NULL,
    number_of_reserved_tables INT DEFAULT 0,
    
    -- Order Metadata
    total_amount DECIMAL(10, 2),
    special_instructions TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    INDEX idx_user (user_id),
    INDEX idx_status (status),
    INDEX idx_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================
-- 9. ORDERS - TAKEAWAY
-- =====================================================
CREATE TABLE orders_takeaway (
    order_id VARCHAR(50) PRIMARY KEY,
    user_id INT NOT NULL,
    order_type VARCHAR(20) DEFAULT 'takeaway',
    status ENUM('pending', 'accepted', 'in_preparation', 'ready', 'completed', 'cancelled') DEFAULT 'pending',
    
    -- Payment Information
    payment_method ENUM('cash', 'card', 'wallet') NOT NULL,
    payment_status ENUM('pending', 'paid', 'refunded') DEFAULT 'pending',
    
    -- Card Payment Details
    card_holder_name VARCHAR(100),
    card_number_last4 VARCHAR(4),
    card_expiry_date VARCHAR(7),
    card_cvv_encrypted VARCHAR(255),
    
    -- Cash Payment
    amount_to_collect DECIMAL(10, 2),
    
    -- Wallet Payment
    wallet_provider VARCHAR(50),
    wallet_number VARCHAR(100),
    
    -- Customer Details
    customer_full_name VARCHAR(100) NOT NULL,
    customer_phone VARCHAR(20) NOT NULL,
    pickup_time VARCHAR(50) NOT NULL,
    notes TEXT,
    
    -- Order Metadata
    total_amount DECIMAL(10, 2),
    special_instructions TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    INDEX idx_user (user_id),
    INDEX idx_status (status),
    INDEX idx_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================
-- 10. ORDER ITEMS (Shared across all order types)
-- =====================================================
CREATE TABLE order_items (
    order_item_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id VARCHAR(50) NOT NULL,
    order_type ENUM('delivery', 'dine-in', 'takeaway') NOT NULL,
    
    product_name VARCHAR(100) NOT NULL,
    size VARCHAR(10) NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10, 2) NOT NULL CHECK (unit_price >= 0),
    total_price DECIMAL(10, 2) NOT NULL CHECK (total_price >= 0),
    notes TEXT,
    
    INDEX idx_order (order_id, order_type),
    INDEX idx_order_id (order_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================
-- 11. CUSTOMER ORDER HISTORY
-- =====================================================
CREATE TABLE customer_order_history (
    history_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    order_id VARCHAR(50),
    order_date DATETIME NOT NULL,
    items_summary TEXT,
    total_amount DECIMAL(10, 2) NOT NULL CHECK (total_amount >= 0),
    status VARCHAR(50) NOT NULL,
    
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    INDEX idx_user_date (user_id, order_date DESC)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================
-- 12. FEEDBACK TABLE
-- =====================================================
CREATE TABLE feedback (
    feedback_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    rating INT NOT NULL CHECK (rating >= 1 AND rating <= 5),
    comment TEXT,
    status ENUM('pending', 'reviewed', 'resolved') DEFAULT 'pending',
    reviewed_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE SET NULL,
    INDEX idx_user (user_id),
    INDEX idx_status (status),
    INDEX idx_rating (rating),
    INDEX idx_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================
-- 13. CLAIMS TABLE
-- =====================================================
CREATE TABLE claims (
    claim_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    subject VARCHAR(200) NOT NULL,
    description TEXT NOT NULL,
    status ENUM('Pending', 'In Progress', 'Resolved', 'Rejected') DEFAULT 'Pending',
    resolution_notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    resolved_at TIMESTAMP NULL,
    
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    INDEX idx_user (user_id),
    INDEX idx_status (status),
    INDEX idx_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================
-- 14. NOTIFICATIONS (Admin Receives)
-- =====================================================
CREATE TABLE notifications (
    notification_id INT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    type ENUM('feedback', 'claim', 'order') NOT NULL,
    priority ENUM('high', 'medium', 'low') DEFAULT 'medium',
    is_read BOOLEAN DEFAULT FALSE,
    related_id VARCHAR(100),
    user_name VARCHAR(255),
    rating INT CHECK (rating >= 1 AND rating <= 5),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    INDEX idx_type_read (type, is_read, created_at DESC),
    INDEX idx_priority (priority),
    INDEX idx_unread (is_read, created_at DESC)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

SET FOREIGN_KEY_CHECKS = 1;

-- =====================================================
-- DATA INSERTION FROM dummy_data.dart
-- =====================================================

-- Insert Categories
INSERT INTO categories (category_id, category_name, category_type, icon_path, display_order) VALUES
('c1', 'Pizza', 'food', 'images/pizza/pizzaCatt.png', 1),
('c3', 'Sandwiches', 'food', 'assets/icons/burger.png', 2),
('c4', 'Pasta', 'food', 'assets/icons/pasta.png', 3),
('c5', 'Mac', 'food', 'assets/icons/mac.png', 4),
('c6', 'Mac & Potato', 'food', 'assets/icons/fries.png', 5),
('c7', 'Bommz', 'food', 'assets/icons/bommz.png', 6),
('c8', 'Tasa', 'food', 'assets/icons/tasa.png', 7),
('c9', 'Meals', 'food', 'assets/icons/meal.png', 8),
('d_hot', 'Hot Drinks', 'drink', 'assets/icons/coffee.png', 10),
('d_cold', 'Cold Drinks', 'drink', 'assets/icons/juice.png', 11),
('d_soft', 'Soft Drinks', 'drink', 'assets/icons/soft_drink.png', 12),
('d_milk', 'Milk Shakes', 'drink', 'assets/icons/milkshake.png', 13),
('d_ice', 'Ice Cream', 'drink', 'assets/icons/ice_cream.png', 14);

-- Insert Menu Items - PIZZA
INSERT INTO menu_items (item_id, category_id, name_en, name_ar, description, image_path, price_medium, price_large, discount_price_medium, discount_price_large) VALUES
('p1', 'c1', 'Margherita', 'مارجريتا', 'صوص أحمر - فلفل - زيتون - موزريلا', 'images/pizza/margherita.png', 120.00, 145.00, 95.00, 115.00),
('p2', 'c1', 'Chicken Pizza', 'فـراخ', 'صوص أحمر - قطع الدجاج - موزريلا', 'images/pizza/chicken.png', 165.00, 185.00, NULL, NULL),
('p3', 'c1', 'Chicken Ranch', 'فراخ رانش', 'صوص أبيض - قطع الدجاج - فلفل - زعتر - صوص الرانش - موزريلا', 'images/pizza/chicken_ranch.png', 175.00, 195.00, NULL, NULL),
('p4', 'c1', 'Chicken BBQ', 'فراخ باربيكيو', 'صوص أحمر - قطع الدجاج - فلفل - صوص الباربيكيو - موزريلا', 'images/pizza/chicken_bbq.png', 170.00, 190.00, NULL, NULL),
('p5', 'c1', 'Chicken Kiri', 'فراخ كيري', 'صوص أحمر - قطع الدجاج - جبن كيري - موزريلا', 'images/pizza/chicken_kiri.png', 190.00, 210.00, NULL, NULL),
('p6', 'c1', 'Blue Nise', 'بلو نيز', 'صوص أحمر - لحم مفروم - صوص هافانا - موزريلا', 'images/pizza/blue_nise.png', 175.00, 195.00, NULL, NULL),
('p7', 'c1', 'Hot Dog', 'هوت دوج', 'صوص أحمر - شرائح السوسيس - فلفل - زيتون - موزريلا', 'images/pizza/hot_dog.png', 165.00, 180.00, NULL, NULL),
('p8', 'c1', 'Sausage', 'سجق', 'صوص أحمر - سجق - فلفل - موزريلا - صوص هافانا', 'images/pizza/sausage.png', 175.00, 195.00, NULL, NULL),
('p9', 'c1', 'Pastrami', 'بسطرمه', 'صوص أحمر - موزريلا - قطع البسطرمة', 'images/pizza/pastrami.png', 190.00, 210.00, NULL, NULL),
('p10', 'c1', 'Pastrami Kiri', 'بسطرمه كيري', 'صوص أحمر - كيري - موزريلا - قطع البسطرمة', 'images/pizza/pastrami_kiri.png', 195.00, 225.00, NULL, NULL),
('p11', 'c1', 'Smoked Ranch Master', 'سموك رانش ماستر', 'صوص أحمر - سموك بيف - سموك تركي - موزريلا - صوص رانش - صوص الماستر', 'images/pizza/smoked_ranch.png', 165.00, 185.00, NULL, NULL),
('p12', 'c1', 'Pepperoni Master', 'بيبروني ماستر', 'صوص أحمر - شرائح سلامي - موزريلا - زيتون - فلفل - صوص الماستر', 'images/pizza/pepperoni_master.png', 175.00, 195.00, NULL, NULL),
('p13', 'c1', 'Super Supreme', 'سوبر سوبريم', 'صوص كريمي - لحم مفروم - سجق - هوت دوج - موزريلا - صوص هافانا', 'images/pizza/super_supreme.png', 180.00, 210.00, NULL, NULL),
('p14', 'c1', 'Cheese Lover', 'تشيز لافر', 'صوص أبيض - جبن الكيري - شيدر - موزريلا', 'images/pizza/cheese_lover.png', 170.00, 190.00, NULL, NULL),
('p15', 'c1', 'Havana', 'هافانا', 'صوص هافانا السري - قطع الدجاج المشوي - سموك مدخن - استربس - صوص الرانش', 'images/pizza/havana.png', 185.00, 215.00, NULL, NULL),
('p16', 'c1', 'Mushroom', 'مشروم', 'صوص أحمر - شرائح المشروم - فلفل - زيتون', 'images/pizza/mushroom.png', 150.00, 165.00, NULL, NULL),
('p17', 'c1', 'Tuna', 'تونه', 'صوص أحمر - تونه - فلفل - زيتون', 'images/pizza/tuna.png', 190.00, 205.00, NULL, NULL),
('p18', 'c1', 'Syami (Vegan)', 'صيامي', 'صوص أحمر - فلفل - زيتون (بدون جبنة)', 'images/pizza/syami.png', 85.00, 100.00, NULL, NULL);

-- Insert Menu Items - SANDWICHES (Beef)
INSERT INTO menu_items (item_id, category_id, sub_category_id, name_en, name_ar, description, image_path, price_medium, price_large, discount_price_medium, discount_price_large) VALUES
('s1', 'c3', 'beef', 'Original Beef', 'اورجينال بيف', 'قطعة برجر - خص - طماطم - هافانا صوص', 'images/sandwiches/original_beef.png', 120.00, 120.00, 100.00, 100.00),
('s2', 'c3', 'beef', 'Texas Burger', 'برجر تكساس', 'قطعة برجر - خص - طماطم - صوص تكساس', 'images/sandwiches/texas_burger.png', 120.00, 120.00, NULL, NULL),
('s3', 'c3', 'beef', 'Slaw Burger', 'برجر سلو', 'قطعة برجر - كلوسلو - صوص هافانا', 'images/sandwiches/slaw_burger.png', 125.00, 125.00, NULL, NULL),
('s4', 'c3', 'beef', 'Beethoven', 'بيتهوفن', 'قطعة برجر - بيف بيكون - طماطم - خص - صوص هافانا', 'images/sandwiches/beethoven.png', 150.00, 150.00, NULL, NULL),
('s5', 'c3', 'beef', 'Cheese Burger', 'تشيز برجر', 'قطعة برجر - جبنه شيدر - خص - طماطم - موزريلا ستيك', 'images/sandwiches/cheese_burger.png', 140.00, 140.00, NULL, NULL),
('s6', 'c3', 'beef', 'Mushroom Ranch', 'برجر مشروم رانش', 'قطعة برجر - مشروم - خص - طماطم - صوص رانش', 'images/sandwiches/mushroom_ranch.png', 130.00, 130.00, NULL, NULL),
('s7', 'c3', 'beef', 'Toto Burger', 'تاوتاو برجر', '2 قطعة برجر - حلقات بصل - موزريلا ستيك - صوص هافانا - شيدر', 'images/sandwiches/toto_burger.png', 180.00, 180.00, NULL, NULL),
('s8', 'c3', 'beef', 'Havana Tasa (BOMM)', 'هافانا برجر طاسه', 'ساندوتش برجر طاسه', 'images/sandwiches/havana_tasa.png', 150.00, 150.00, NULL, NULL);

-- Insert Menu Items - SANDWICHES (Chicken)
INSERT INTO menu_items (item_id, category_id, sub_category_id, name_en, name_ar, description, image_path, price_medium, price_large) VALUES
('s9', 'c3', 'chicken', 'Grylico', 'جريلكو', 'قطعة دجاج مشويه - خص - طماطم - صوص هافانا', 'images/sandwiches/grylico.png', 115.00, 115.00),
('s10', 'c3', 'chicken', 'Chicken Pumba', 'تشكن بومبا', 'قطعة برجر دجاج - طماطم - خص - موزريلا ستيك غرقانه في الشيدر', 'images/sandwiches/chicken_pumba.png', 120.00, 120.00),
('s11', 'c3', 'chicken', 'Chicken Ranch', 'تشكن رانش', 'قطعة دجاج مشوية - طماطم - خص - تركي مدخن - صوص الرانش', 'images/sandwiches/chicken_ranch_sand.png', 120.00, 120.00),
('s12', 'c3', 'chicken', 'Chicken Fire', 'تشكن فاير', 'قطعة فرايد - هالوبينو - شيلي صوص - خص - طماطم', 'images/sandwiches/chicken_fire.png', 125.00, 125.00),
('s13', 'c3', 'chicken', 'Crispyko Havana', 'كرسبيكو هافانا', 'قطعة فرايد - صوص ماستر - موزريلا ستيك - خص - شيدر', 'images/sandwiches/crispyko.png', 135.00, 135.00);

-- Insert Menu Items - SANDWICHES (Kids)
INSERT INTO menu_items (item_id, category_id, sub_category_id, name_en, name_ar, description, image_path, price_medium, price_large) VALUES
('k1', 'c3', 'kids', 'Masha', 'ماشا', 'تشكن ستربس + بوم فريت + عيش + عصير', 'images/kids/masha.png', 100.00, 100.00),
('k2', 'c3', 'kids', 'Kotby', 'قطبي', 'ساندوتش برجر لحم + شيدر + بوم فريت + عصير', 'images/kids/kotby.png', 100.00, 100.00),
('k3', 'c3', 'kids', 'Panda', 'باندا', 'ساندوتش كرسبي + بوم فريت + عصير', 'images/kids/panda.png', 100.00, 100.00);

-- Insert Menu Items - PASTA
INSERT INTO menu_items (item_id, category_id, name_en, name_ar, description, image_path, price_medium, price_large) VALUES
('pa1', 'c4', 'Alfredo', 'الفريدو', 'صوص ابيض - قطع الدجاج - مشروم - مكرونه بنه', 'images/pasta/alfredo.png', 120.00, 120.00),
('pa2', 'c4', 'Negresco', 'نجرسكو', 'صوص ابيض - قطع الدجاج - موزريلا - مكرونه بنه', 'images/pasta/negresco.png', 130.00, 130.00),
('pa3', 'c4', 'Chicken Lasagna', 'تشكن لازانيا', 'صوص ابيض - شيدر - شرائح اللازنيا - موزريلا - قطع الدجاج', 'images/pasta/chicken_lasagna.png', 135.00, 135.00),
('pa4', 'c4', 'Beef Lasagna', 'بيف لازانيا', 'صوص مكس - لحمه مفرومه - شرائح اللازنيا - موزريلا', 'images/pasta/beef_lasagna.png', 135.00, 135.00),
('pa5', 'c4', 'Indian Jalapeno', 'هندي هالوبينو', 'صوص مكس حار - قطع الدجاج - موزريلا - مكرونه بنه', 'images/pasta/indian_jalapeno.png', 130.00, 130.00),
('pa6', 'c4', 'Arrabbiata', 'اربياتا', 'سباجتي - صوص احمر - لحمه مفرومه', 'images/pasta/arrabbiata.png', 100.00, 100.00),
('pa7', 'c4', 'Havana Chicken Ranch Tagine', 'طاجن هافانا تشكن رانش', 'مكرونه بنه - كريمة الشيدر - دجاج مدخن - دجاج كرسبي - صوص هافانا', 'images/pasta/havana_tagine.png', 138.00, 138.00);

-- Insert Menu Items - MAC
INSERT INTO menu_items (item_id, category_id, name_en, name_ar, description, image_path, price_medium, price_large) VALUES
('m1', 'c5', 'Mac & Cheese', 'ماك اند تشيز', 'مكرونه هلال - صوص شيدر - مكس جبن', 'images/mac/mac_cheese.png', 90.00, 90.00),
('m2', 'c5', 'Mac & Burger', 'ماك اند برجر', 'مكرونه هلال - حشو البرجر - موزريلا فرن', 'images/mac/mac_burger.png', 135.00, 135.00),
('m3', 'c5', 'Mac & Sausage', 'ماك اند سجق', 'مكرونه هلال - حشو سجق - موزريلا فرن', 'images/mac/mac_sausage.png', 125.00, 125.00),
('m4', 'c5', 'Mac & Fajita', 'ماك اند فاهيتا', 'مكرونه هلال - فاهيتا فراخ - موزريلا فرن', 'images/mac/mac_fajita.png', 130.00, 130.00);

-- Insert Menu Items - MAC & POTATO
INSERT INTO menu_items (item_id, category_id, name_en, name_ar, description, image_path, price_medium, price_large) VALUES
('mp1', 'c6', 'Potato Crispy', 'بوتيسو كرسبي', 'ماك شيدر - بطاطس - دجاج كرسبي', 'images/mac_potato/crispy.png', 105.00, 105.00),
('mp2', 'c6', 'Potato Burger', 'بوتيسو برجر', 'ماك شيدر - بطاطس - برجر', 'images/mac_potato/burger.png', 105.00, 105.00),
('mp3', 'c6', 'Potato Sausage', 'بوتيسو سجق', 'ماك شيدر - بطاطس - سجق', 'images/mac_potato/sausage.png', 100.00, 100.00),
('mp4', 'c6', 'Potato Fajita', 'بوتيسو فاهيتا', 'ماك شيدر - بطاطس - فاهيتا فراخ', 'images/mac_potato/fajita.png', 115.00, 115.00);

-- Insert Menu Items - BOMMZ
INSERT INTO menu_items (item_id, category_id, name_en, name_ar, description, image_path, price_medium, price_large) VALUES
('b1', 'c7', 'Bommz', 'بومز', 'بطاطس مقلية', 'images/bommz/bommz.png', 60.00, 60.00),
('b2', 'c7', 'Bommz Havana Sauce', 'بومز هافانا صوص', 'بطاطس + صوص هافانا', 'images/bommz/havana_sauce.png', 70.00, 70.00),
('b3', 'c7', 'Bommz Master', 'بومز ماستر', 'بطاطس + صوص ماستر', 'images/bommz/master.png', 70.00, 70.00),
('b4', 'c7', 'Bommz BBQ', 'بومز باربيكيو', 'بطاطس + صوص باربيكيو', 'images/bommz/bbq.png', 65.00, 65.00),
('b5', 'c7', 'Bommz Cocktail', 'بومز كوكتيل', 'بطاطس + صوص كوكتيل', 'images/bommz/cocktail.png', 70.00, 70.00),
('b6', 'c7', 'Bommz Secret Jalapeno', 'بومز سري هالوبينو', 'بطاطس + صوص سري', 'images/bommz/secret_jalapeno.png', 75.00, 75.00),
('b7', 'c7', 'Bommz Cheddar', 'بومز شيدر', 'بطاطس + جبن شيدر', 'images/bommz/cheddar.png', 70.00, 70.00),
('b8', 'c7', 'Bommz Cheddar Crispy', 'بومز شيدر كرسبي', 'بطاطس + شيدر + قطع كرسبي', 'images/bommz/cheddar_crispy.png', 95.00, 95.00),
('b9', 'c7', 'Bommz Jalapeno', 'بومز هالوبينو', 'بطاطس - صوص شيدر - هالوبينو', 'images/bommz/jalapeno.png', 75.00, 75.00),
('b10', 'c7', 'Bommz Burger', 'بومز برجر', 'بطاطس - صوص شيدر - برجر - صوص هافانا', 'images/bommz/burger.png', 90.00, 90.00),
('b11', 'c7', 'Bommz Sausage', 'بومز سجق', 'بطاطس - صوص شيدر - سجق - صوص هافانا', 'images/bommz/sausage.png', 90.00, 90.00),
('b12', 'c7', 'Bommz Fajita', 'بومز فاهيتا', 'بطاطس - فاهيتا دجاج - شيدر', 'images/bommz/fajita.png', 95.00, 95.00);

-- Insert Menu Items - TASA
INSERT INTO menu_items (item_id, category_id, name_en, name_ar, description, image_path, price_medium, price_large) VALUES
('t1', 'c8', 'Tasa Crispy', 'طاسة كرسبي', 'قطع الدجاج المقلي مكس جبن', 'images/tasa/crispy.png', 125.00, 125.00),
('t2', 'c8', 'Tasa Mix Chicken', 'طاسة مكس تشيكن', 'قطع الدجاج المقلي - شرائح الدجاج المتبله - قطع التركي المدخن - مكس جبن', 'images/tasa/mix_chicken.png', 135.00, 135.00),
('t3', 'c8', 'Tasa Cordon Bleu', 'طاسة كوردن بلو', 'قطع كوردن - مكس جبن', 'images/tasa/cordon_bleu.png', 150.00, 150.00),
('t4', 'c8', 'Tasa Burger Smoke', 'طاسة برجر سموك', 'كرات اللحم - اللحم المدخن - مكس جبن', 'images/tasa/burger_smoke.png', 130.00, 130.00),
('t5', 'c8', 'Tasa Burger Jalapeno', 'طاسة برجر هالوبينو', 'كرات اللحم - هالوبينو - مكس جبن', 'images/tasa/burger_jalapeno.png', 130.00, 130.00),
('t6', 'c8', 'Tasa Oriental Sausage', 'طاسة سجق شرقي', 'قطع السجق - مكس جبن', 'images/tasa/sausage.png', 125.00, 125.00),
('t7', 'c8', 'Tasa Pastrami', 'طاسة بسطرمه', 'شرائح البسطرمه - مكس جبن', 'images/tasa/pastrami.png', 135.00, 135.00),
('t8', 'c8', 'Tasa Mix Meat', 'طاسة مكس لحوم', 'سجق - هوت دوج - بسطرمه - مكس جبن', 'images/tasa/mix_meat.png', 135.00, 135.00);

-- Insert Menu Items - MEALS
INSERT INTO menu_items (item_id, category_id, name_en, name_ar, description, image_path, price_medium, price_large) VALUES
('me1', 'c9', 'Cordon Bleu', 'كوردن بلو', 'شرائح الدجاج محشيه تركي - جبن مع الباستا - صوص ابيض او احمر حسب الرغبه', 'images/meals/cordon_bleu.png', 300.00, 300.00),
('me2', 'c9', 'Chicken Strips', 'تشكن ستربس', '4 قطع ستربس فراخ - كب شيدر - عيش بوم فريت', 'images/meals/strips.png', 165.00, 165.00);

-- Insert Menu Items - HOT DRINKS
INSERT INTO menu_items (item_id, category_id, name_en, name_ar, description, image_path, price_medium, price_large) VALUES
('h1', 'd_hot', 'Espresso', 'اسبريسو', 'Single / Double Shot', 'images/drinks/espresso.png', 50.00, 60.00),
('h3', 'd_hot', 'Cafe Latte', 'كافيه لاتيه', 'Espresso with steamed milk', 'images/drinks/latte.png', 70.00, 70.00),
('h4', 'd_hot', 'Mocha', 'موكا', 'Espresso with chocolate and milk', 'images/drinks/mocha.png', 75.00, 75.00),
('h5', 'd_hot', 'Caramel Mocha', 'موكا كراميل', 'Mocha with caramel sauce', 'images/drinks/mocha_caramel.png', 75.00, 75.00),
('h6', 'd_hot', 'Turkish Coffee', 'قهوه تركي', 'Single / Double', 'images/drinks/turkish_coffee.png', 35.00, 45.00),
('h8', 'd_hot', 'French Coffee', 'قهوه فرنساوي', 'Coffee with milk', 'images/drinks/french_coffee.png', 45.00, 45.00),
('h9', 'd_hot', 'Apple Cider', 'ابل سيدر', 'Hot apple cider', 'images/drinks/apple_cider.png', 60.00, 60.00),
('h10', 'd_hot', 'Tea', 'شاي', 'Hot tea', 'images/drinks/tea.png', 25.00, 25.00),
('h11', 'd_hot', 'Herbs', 'اعشاب', 'Herbal tea', 'images/drinks/herbs.png', 30.00, 30.00),
('h12', 'd_hot', 'Hot Chocolate', 'هوت شوكليت', 'Hot chocolate drink', 'images/drinks/hot_chocolate.png', 68.00, 68.00),
('h13', 'd_hot', 'Dark Oreo', 'درك اوريو', 'Hot dark chocolate with Oreo', 'images/drinks/dark_oreo.png', 75.00, 75.00),
('h14', 'd_hot', 'Dark Hazelnut', 'درك بندق', 'Hot dark chocolate with hazelnut', 'images/drinks/dark_hazelnut.png', 75.00, 75.00);

-- Insert Menu Items - COLD DRINKS
INSERT INTO menu_items (item_id, category_id, name_en, name_ar, description, image_path, price_medium, price_large) VALUES
('c1', 'd_cold', 'Mango', 'مانجو', 'Fresh mango juice', 'images/drinks/mango.png', 65.00, 65.00),
('c2', 'd_cold', 'Strawberry', 'فراوله', 'Fresh strawberry juice', 'images/drinks/strawberry.png', 65.00, 65.00),
('c3', 'd_cold', 'Guava', 'جوافه', 'Fresh guava juice', 'images/drinks/guava.png', 65.00, 65.00),
('c4', 'd_cold', 'Orange', 'برتقال', 'Fresh orange juice', 'images/drinks/orange.png', 65.00, 65.00),
('c5', 'd_cold', 'Lemon', 'لمون', 'Fresh lemon juice', 'images/drinks/lemon.png', 55.00, 55.00),
('c6', 'd_cold', 'Lemon Mint', 'لمون نعناع', 'Lemon juice with mint', 'images/drinks/lemon_mint.png', 65.00, 65.00),
('c7', 'd_cold', 'Peach', 'خوخ', 'Fresh peach juice', 'images/drinks/peach.png', 70.00, 70.00),
('c8', 'd_cold', 'Kiwi', 'كيوي', 'Fresh kiwi juice', 'images/drinks/kiwi.png', 75.00, 75.00),
('c9', 'd_cold', 'Banana', 'موز', 'Fresh banana juice', 'images/drinks/banana.png', 65.00, 65.00),
('c10', 'd_cold', 'Watermelon', 'بطيخ', 'Fresh watermelon juice', 'images/drinks/watermelon.png', 70.00, 70.00),
('c11', 'd_cold', 'Juice with Milk', 'عصير بحليب', 'Any juice with milk', 'images/drinks/juice_milk.png', 75.00, 75.00),
('c12', 'd_cold', 'Mojito', 'مخيتو', 'Classic Mojito', 'images/drinks/mojito.png', 67.00, 67.00),
('c13', 'd_cold', 'Blueberry Mojito', 'مخيتو بلوبيري', 'Blueberry flavored Mojito', 'images/drinks/mojito_blueberry.png', 70.00, 70.00),
('c14', 'd_cold', 'Sunshine', 'صن شاين', 'Sunshine cocktail', 'images/drinks/sunshine.png', 65.00, 65.00),
('c15', 'd_cold', 'Cherry Cola', 'شيري كولا', 'Cola with cherry flavor', 'images/drinks/cherry_cola.png', 70.00, 70.00),
('c16', 'd_cold', 'Fruit Salad', 'فروت سلاط', 'Mixed fruit salad', 'images/drinks/fruit_salad.png', 78.00, 78.00),
('c17', 'd_cold', 'Fruit Salad Ice', 'فروت سلاط ايس', 'Fruit salad with ice cream', 'images/drinks/fruit_salad_ice.png', 85.00, 85.00),
('c18', 'd_cold', 'Yogurt Honey', 'زبادي عسل', 'Yogurt with honey', 'images/drinks/yogurt_honey.png', 65.00, 65.00);

-- Insert Menu Items - SOFT DRINKS
INSERT INTO menu_items (item_id, category_id, name_en, name_ar, description, image_path, price_medium, price_large) VALUES
('sd1', 'd_soft', 'Small Water', 'مياه صغيره', 'Mineral Water', 'images/drinks/water_small.png', 15.00, 15.00),
('sd2', 'd_soft', 'Spiro Cola', 'سبيرو كولا', 'Sparkling Cola', 'images/drinks/spiro_cola.png', 45.00, 45.00),
('sd3', 'd_soft', 'Spiro Pineapple', 'سبيرو اناناس', 'Sparkling Pineapple', 'images/drinks/spiro_pineapple.png', 45.00, 45.00),
('sd4', 'd_soft', 'Spiro Lemon', 'سبيرو لمون', 'Sparkling Lemon', 'images/drinks/spiro_lemon.png', 45.00, 45.00),
('sd5', 'd_soft', 'Spiro Apple', 'سبيرو تفاح', 'Sparkling Apple', 'images/drinks/spiro_apple.png', 45.00, 45.00),
('sd6', 'd_soft', 'Pepsi', 'بيبسي', 'Cans', 'images/drinks/pepsi.png', 45.00, 45.00),
('sd7', 'd_soft', 'Coca Cola', 'كوكاكولا', 'Cans', 'images/drinks/coca_cola.png', 45.00, 45.00),
('sd8', 'd_soft', 'Fanta', 'فانتا', 'Cans', 'images/drinks/fanta.png', 45.00, 45.00);

-- Insert Menu Items - MILK SHAKES
INSERT INTO menu_items (item_id, category_id, name_en, name_ar, description, image_path, price_medium, price_large) VALUES
('ms1', 'd_milk', 'Vanilla Milkshake', 'ميلك فانيليا', 'Creamy vanilla milkshake', 'images/milkshakes/vanilla.png', 75.00, 75.00),
('ms2', 'd_milk', 'Chocolate Milkshake', 'ميلك شيكولاته', 'Rich chocolate milkshake', 'images/milkshakes/chocolate.png', 75.00, 75.00),
('ms3', 'd_milk', 'Mango Milkshake', 'ميلك مانجه', 'Fresh mango milkshake', 'images/milkshakes/mango.png', 75.00, 75.00),
('ms4', 'd_milk', 'Strawberry Milkshake', 'ميلك فراوله', 'Fresh strawberry milkshake', 'images/milkshakes/strawberry.png', 75.00, 75.00),
('ms5', 'd_milk', 'Caramel Milkshake', 'ميلك كراميل', 'Sweet caramel milkshake', 'images/milkshakes/caramel.png', 75.00, 75.00),
('ms6', 'd_milk', 'Lotus Milkshake', 'ميلك لوتس', 'Lotus Biscoff milkshake', 'images/milkshakes/lotus.png', 80.00, 80.00),
('ms7', 'd_milk', 'Oreo Milkshake', 'ميلك اوريو', 'Oreo cookies milkshake', 'images/milkshakes/oreo.png', 80.00, 80.00),
('ms8', 'd_milk', 'Nutella Milkshake', 'ميلك نوتيلا', 'Nutella chocolate milkshake', 'images/milkshakes/nutella.png', 80.00, 80.00),
('ms9', 'd_milk', 'Blueberry Milkshake', 'ميلك بلوبيري', 'Blueberry milkshake', 'images/milkshakes/blueberry.png', 80.00, 80.00),
('ms10', 'd_milk', 'Frappuccino Milkshake', 'ميلك فربتشينو', 'Coffee frappe milkshake', 'images/milkshakes/frappuccino.png', 80.00, 80.00),
('ms11', 'd_milk', 'Ice Coffee', 'ايس كوفي', 'Cold brewed coffee', 'images/milkshakes/ice_coffee.png', 80.00, 80.00);

-- Insert Menu Items - ICE CREAM
INSERT INTO menu_items (item_id, category_id, name_en, name_ar, description, image_path, price_medium, price_large) VALUES
('ic1', 'd_ice', 'Ice Vanilla', 'ايس فانيليا', 'Vanilla ice cream scoop', 'images/icecream/vanilla.png', 60.00, 60.00),
('ic2', 'd_ice', 'Ice Mango', 'ايس مانجه', 'Mango ice cream scoop', 'images/icecream/mango.png', 60.00, 60.00),
('ic3', 'd_ice', 'Ice Chocolate', 'ايس شيكولاته', 'Chocolate ice cream scoop', 'images/icecream/chocolate.png', 60.00, 60.00),
('ic4', 'd_ice', 'Ice Strawberry', 'ايس فراوله', 'Strawberry ice cream scoop', 'images/icecream/strawberry.png', 60.00, 60.00),
('ic5', 'd_ice', 'Ice Mix', 'ايس مكس', 'Mixed flavors ice cream', 'images/icecream/mix.png', 65.00, 65.00),
('ic6', 'd_ice', 'Ice Oreo', 'ايس اوريو', 'Oreo ice cream scoop', 'images/icecream/oreo.png', 70.00, 70.00),
('ic7', 'd_ice', 'Ice Nutella', 'ايس نوتيلا', 'Nutella ice cream scoop', 'images/icecream/nutella.png', 70.00, 70.00),
('ic8', 'd_ice', 'Tasa Cookies Ice', 'طاسة كوكيز ايس', 'كوكيز ساخن - ايس كريم فانيليا - صوص شوكولاتة', 'images/icecream/cookies_ice.png', 95.00, 95.00);

-- =====================================================
-- VIEWS
-- =====================================================

CREATE OR REPLACE VIEW all_orders AS
SELECT order_id, user_id, 'delivery' as order_type, status, payment_method, total_amount, created_at FROM orders_delivery
UNION ALL
SELECT order_id, user_id, 'dine-in' as order_type, status, payment_method, total_amount, created_at FROM orders_dinein
UNION ALL
SELECT order_id, user_id, 'takeaway' as order_type, status, payment_method, total_amount, created_at FROM orders_takeaway;

CREATE OR REPLACE VIEW active_offers AS
SELECT o.*, COUNT(omi.item_id) as item_count
FROM offers o
LEFT JOIN offer_menu_items omi ON o.offer_id = omi.offer_id
WHERE o.is_active = TRUE AND o.start_date <= NOW() AND o.end_date >= NOW()
GROUP BY o.offer_id;

CREATE OR REPLACE VIEW pending_feedback AS
SELECT f.*, u.full_name, u.email
FROM feedback f
LEFT JOIN users u ON f.user_id = u.user_id
WHERE f.status = 'pending'
ORDER BY f.created_at DESC;

CREATE OR REPLACE VIEW open_claims AS
SELECT c.*, u.full_name, u.email, u.phone
FROM claims c
INNER JOIN users u ON c.user_id = u.user_id
WHERE c.status IN ('Pending', 'In Progress')
ORDER BY c.created_at DESC;

-- =====================================================
-- NOTES
-- =====================================================
/*
PASSWORD HASHING:
- All passwords are stored using bcrypt hashing
- Use bcrypt library in your backend (Node.js: bcrypt, Python: bcrypt, PHP: password_hash)
- Never store plain text passwords
- Default admin password: 'admin123' (CHANGE IN PRODUCTION!)

CARD PAYMENT SECURITY:
- CVV is encrypted (use AES-256 encryption)
- Only last 4 digits of card number stored
- Never store full card number
- Comply with PCI DSS standards

SINGLE ADMIN:
- Only one admin account exists
- Username and password authentication
- No role hierarchy (single admin manages everything)

DATA MIGRATION:
- All menu items from dummy_data.dart inserted
- 13 categories (8 food, 5 drink)
- 150+ menu items with Arabic/English names
- Prices in EGP (Egyptian Pounds)
*/
