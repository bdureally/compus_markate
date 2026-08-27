-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================================
-- DROP existing tables in reverse dependency order (safe reset)
-- ============================================================
DROP TABLE IF EXISTS notifications CASCADE;
DROP TABLE IF EXISTS favorites CASCADE;
DROP TABLE IF EXISTS reviews CASCADE;
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS cart_items CASCADE;
DROP TABLE IF EXISTS carts CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS users CASCADE;

-- ============================================================
-- USERS
-- ============================================================
CREATE TABLE users (
  id            UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  name          VARCHAR(255) NOT NULL,
  email         VARCHAR(255) UNIQUE NOT NULL,
  password      TEXT         NOT NULL,
  role          VARCHAR(20)  NOT NULL CHECK (role IN ('admin', 'student', 'merchant')),
  profile_image TEXT,
  status        VARCHAR(20)  NOT NULL DEFAULT 'active'
                             CHECK (status IN ('active', 'suspended', 'pending')),
  university_name VARCHAR(255),
  phone         VARCHAR(50),
  created_at    TIMESTAMPTZ  DEFAULT NOW()
);

-- ============================================================
-- PRODUCTS
-- ============================================================
CREATE TABLE products (
  id            UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  name          VARCHAR(255)  NOT NULL,
  description   TEXT,
  price         NUMERIC(10,2) NOT NULL,
  category      VARCHAR(100)  NOT NULL,
  image_url     TEXT,
  merchant_id   UUID          NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status        VARCHAR(20)   NOT NULL DEFAULT 'active'
                              CHECK (status IN ('active', 'suspended')),
  rating        NUMERIC(3,2)  DEFAULT 0,
  reviews_count INT           DEFAULT 0,
  created_at    TIMESTAMPTZ   DEFAULT NOW()
);

-- ============================================================
-- CART
-- ============================================================
CREATE TABLE carts (
  id         UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  student_id UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(student_id)
);

CREATE TABLE cart_items (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  cart_id    UUID NOT NULL REFERENCES carts(id) ON DELETE CASCADE,
  product_id UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  quantity   INT  NOT NULL DEFAULT 1 CHECK (quantity > 0),
  UNIQUE(cart_id, product_id)
);

-- ============================================================
-- ORDERS
-- ============================================================
CREATE TABLE orders (
  id                    UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  student_id            UUID          NOT NULL REFERENCES users(id),
  merchant_id           UUID          NOT NULL REFERENCES users(id),
  status                VARCHAR(20)   NOT NULL DEFAULT 'pending'
                                      CHECK (status IN ('pending','confirmed','out_for_delivery','delivered','cancelled')),
  total_price           NUMERIC(10,2) NOT NULL,
  university_name       VARCHAR(255),
  campus_name           VARCHAR(255),
  phone_number          VARCHAR(50),
  delivery_location     TEXT,
  delivery_instructions TEXT,
  payment_method        VARCHAR(20)   DEFAULT 'cash'
                                      CHECK (payment_method IN ('cash','mobile','banking')),
  payment_screenshot    TEXT,
  created_at            TIMESTAMPTZ   DEFAULT NOW()
);

CREATE TABLE order_items (
  id             UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  order_id       UUID          NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  product_id     UUID          NOT NULL REFERENCES products(id),
  quantity       INT           NOT NULL,
  price_snapshot NUMERIC(10,2) NOT NULL
);

-- ============================================================
-- REVIEWS
-- ============================================================
CREATE TABLE reviews (
  id         UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  product_id UUID        NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  student_id UUID        NOT NULL REFERENCES users(id)   ON DELETE CASCADE,
  rating     INT         NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment    TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(product_id, student_id)
);

-- ============================================================
-- FAVORITES
-- ============================================================
CREATE TABLE favorites (
  id         UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  student_id UUID        NOT NULL REFERENCES users(id)    ON DELETE CASCADE,
  product_id UUID        NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(student_id, product_id)
);

-- ============================================================
-- NOTIFICATIONS
-- ============================================================
CREATE TABLE notifications (
  id         UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id    UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  message    TEXT        NOT NULL,
  is_read    BOOLEAN     DEFAULT FALSE,
  order_id   UUID        REFERENCES orders(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- INDEXES
-- ============================================================
CREATE INDEX idx_products_merchant   ON products(merchant_id);
CREATE INDEX idx_products_category   ON products(category);
CREATE INDEX idx_orders_student      ON orders(student_id);
CREATE INDEX idx_orders_merchant     ON orders(merchant_id);
CREATE INDEX idx_notifications_user  ON notifications(user_id);
CREATE INDEX idx_cart_items_cart     ON cart_items(cart_id);
CREATE INDEX idx_reviews_product     ON reviews(product_id);

-- ============================================================
-- SEED: default admin  (password: admin123)
-- ============================================================
INSERT INTO users (name, email, password, role, status)
VALUES (
  'Admin',
  'admin@campus.edu.et',
  '$2b$12$wTsCFaVwD6Q/mJKs0P.P0.q8kJaxBPOnENY.SnsFL8X5qsVfQTZQO',
  'admin',
  'active'
) ON CONFLICT (email) DO NOTHING;
