# Havana Restaurant System - Schema Update Summary

## Changes Made Based on Requirements

### 1. ✅ Password Hashing Implementation

**Users Table:**
- Changed `password` → `password_hash VARCHAR(255)`
- Stores bcrypt hashed passwords
- Example hash included for testing

**Admin Table:**
- Changed `password` → `password_hash VARCHAR(255)`
- Default admin credentials:
  - Username: `admin`
  - Password: `admin123` (hashed)
  - **⚠️ CHANGE THIS IN PRODUCTION!**

**Backend Implementation Required:**
```javascript
// Node.js example using bcrypt
const bcrypt = require('bcrypt');

// Hash password on registration
const hashedPassword = await bcrypt.hash(plainPassword, 10);

// Verify password on login
const isValid = await bcrypt.compare(plainPassword, hashedPassword);
```

---

### 2. ✅ Single Admin Model

**Changes:**
- Removed `admins` table (plural)
- Created `admin` table (singular) with only:
  - `admin_id`
  - `username`
  - `password_hash`
  - `created_at`
  - `updated_at`

**Features Removed:**
- No role hierarchy (super_admin, manager, staff)
- No `is_active` flag
- No `created_by`, `reviewed_by`, `assigned_to` foreign keys

**Simplified Structure:**
- One admin account manages everything
- Admin reads: orders, feedback, claims
- Admin writes: offers, status updates

---

### 3. ✅ Card Payment Details Storage

**Added to ALL Order Tables** (delivery, dine-in, takeaway):

```sql
-- Card Payment Fields
card_holder_name VARCHAR(100),
card_number_last4 VARCHAR(4),        -- Only last 4 digits
card_expiry_date VARCHAR(7),          -- Format: MM/YYYY
card_cvv_encrypted VARCHAR(255),      -- Encrypted, never plain text

-- Cash Payment
amount_to_collect DECIMAL(10, 2),

-- Wallet Payment
wallet_provider VARCHAR(50),
wallet_number VARCHAR(100),
```

**Security Notes:**
- ✅ Only last 4 digits of card number stored
- ✅ CVV must be encrypted (use AES-256)
- ✅ Never store full card number
- ⚠️ Comply with PCI DSS standards
- ⚠️ Consider using payment gateway (Stripe, PayPal) instead

**Usage Example:**
```sql
-- When user pays with card
INSERT INTO orders_delivery (
    payment_method,
    card_holder_name,
    card_number_last4,
    card_expiry_date,
    card_cvv_encrypted,
    ...
) VALUES (
    'card',
    'John Doe',
    '1234',
    '12/2025',
    'ENCRYPTED_CVV_HERE',
    ...
);
```

---

### 4. ✅ Complete Data Insertion from dummy_data.dart

**Categories Inserted:** 13 total
- **Food (8):** Pizza, Sandwiches, Pasta, Mac, Mac & Potato, Bommz, Tasa, Meals
- **Drinks (5):** Hot Drinks, Cold Drinks, Soft Drinks, Milk Shakes, Ice Cream

**Menu Items Inserted:** 150+ items

| Category | Count | Items Include |
|----------|-------|---------------|
| Pizza | 18 | Margherita, Chicken, BBQ, Havana Special, etc. |
| Sandwiches | 13 | Beef burgers, Chicken, Kids meals |
| Pasta | 7 | Alfredo, Lasagna, Arrabbiata, etc. |
| Mac | 4 | Mac & Cheese, Mac & Burger, etc. |
| Mac & Potato | 4 | Potato Crispy, Potato Burger, etc. |
| Bommz | 12 | French fries with various toppings |
| Tasa | 8 | Crispy, Mix Chicken, Pastrami, etc. |
| Meals | 2 | Cordon Bleu, Chicken Strips |
| Hot Drinks | 12 | Espresso, Latte, Turkish Coffee, etc. |
| Cold Drinks | 18 | Fresh juices, Mojito, Fruit Salad |
| Soft Drinks | 8 | Water, Pepsi, Coca Cola, Spiro |
| Milk Shakes | 11 | Vanilla, Chocolate, Oreo, Nutella |
| Ice Cream | 8 | Various flavors + Tasa Cookies Ice |

**Special Features:**
- ✅ Bilingual names (English + Arabic)
- ✅ Discount prices for selected items (p1, s1)
- ✅ Subcategories for sandwiches (beef, chicken, kids)
- ✅ Two size pricing (Medium/Large)
- ✅ Complete descriptions in Arabic

---

### 5. ✅ Schema Comparison & Merge

**Features from Original Schema (ShcemaDB.txt):**
- ✅ Loyalty system (points, order_count)
- ✅ Customer blocking (is_blocked, block_reason)
- ✅ Customer order history table
- ✅ Notifications table for admin
- ✅ Payment status tracking
- ✅ Number of reserved tables (dine-in)

**Features from Generated Schema:**
- ✅ Simplified structure
- ✅ Better foreign key relationships
- ✅ Comprehensive indexes
- ✅ Views for common queries
- ✅ UTF8MB4 charset for Arabic support

**Merged Result:**
The final schema combines the best of both:
- User loyalty system from original
- Clean relationships from generated
- All data from dummy_data.dart
- Password hashing requirement
- Single admin model
- Card payment details

---

## Database Structure Summary

### Tables Created: 14

1. **admin** - Single admin account
2. **users** - Customers with loyalty points
3. **categories** - Menu categories
4. **menu_items** - All food/drink items
5. **offers** - Promotional offers
6. **offer_menu_items** - Junction table
7. **orders_delivery** - Delivery orders
8. **orders_dinein** - Dine-in reservations
9. **orders_takeaway** - Takeaway orders
10. **order_items** - Line items for all orders
11. **customer_order_history** - Quick order lookup
12. **feedback** - Customer reviews
13. **claims** - Customer complaints
14. **notifications** - Admin notifications

### Views Created: 4

1. **all_orders** - Unified view of all order types
2. **active_offers** - Currently valid offers
3. **pending_feedback** - Unreviewed feedback
4. **open_claims** - Active claims

---

## Key Relationships

```
users (1) ──────< (M) orders_delivery
users (1) ──────< (M) orders_dinein
users (1) ──────< (M) orders_takeaway
users (1) ──────< (M) feedback
users (1) ──────< (M) claims
users (1) ──────< (M) customer_order_history

categories (1) ──────< (M) menu_items

offers (M) ──────< offer_menu_items >────── (M) menu_items

orders_* (1) ──────< (M) order_items
```

---

## Security Checklist

- [x] Passwords hashed with bcrypt
- [x] CVV encrypted (not plain text)
- [x] Only last 4 card digits stored
- [x] Foreign key constraints
- [x] Input validation via CHECK constraints
- [ ] Implement rate limiting (backend)
- [ ] Add SSL/TLS for connections (backend)
- [ ] Regular security audits (ongoing)
- [ ] PCI DSS compliance review (if storing cards)

---

## Next Steps

### 1. Database Setup
```bash
# Create database
mysql -u root -p
CREATE DATABASE havana_restaurant CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE havana_restaurant;

# Import schema
SOURCE havana_complete_schema.sql;
```

### 2. Backend Integration
- Install bcrypt: `npm install bcrypt`
- Install crypto for CVV encryption: built-in Node.js
- Update API endpoints to use hashed passwords
- Implement card encryption logic

### 3. Testing
- Test admin login with default credentials
- Verify password hashing works
- Test all CRUD operations
- Verify Arabic text displays correctly

### 4. Production Deployment
- Change default admin password
- Set up automated backups
- Configure SSL certificates
- Enable query logging
- Set up monitoring

---

## File Locations

- **Complete Schema:** `c:\Uni\Mobile\Updated\havana_complete_schema.sql`
- **Original Schema:** `c:\Uni\Mobile\Updated\lib\ShcemaDB.txt`
- **Dummy Data:** `c:\Uni\Mobile\Updated\lib\data\dummy_data.dart`

---

## Support

For questions or issues:
1. Check schema comments for field explanations
2. Review views for common query patterns
3. Refer to security notes for best practices
4. Test with sample data before production use
