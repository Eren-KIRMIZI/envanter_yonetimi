-- stokya veritabani semasi
-- Firestore'dan PostgreSQL'e gecis icin hazirlanan tablolar

DROP TABLE IF EXISTS appointments CASCADE;
DROP TABLE IF EXISTS notes CASCADE;
DROP TABLE IF EXISTS credits CASCADE;
DROP TABLE IF EXISTS sales CASCADE;
DROP TABLE IF EXISTS inventory CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS users CASCADE;

CREATE TABLE users (
  id            SERIAL PRIMARY KEY,
  email         TEXT UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,
  name          TEXT NOT NULL DEFAULT '',
  role          TEXT NOT NULL DEFAULT 'employee', -- 'admin' | 'employee'
  business_name TEXT,
  phone         TEXT,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  last_login_at TIMESTAMPTZ,
  is_active     BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE products (
  id             SERIAL PRIMARY KEY,
  name           TEXT NOT NULL,
  brand          TEXT NOT NULL DEFAULT '',
  barcode        TEXT NOT NULL DEFAULT '',
  sku            TEXT NOT NULL DEFAULT '',
  description    TEXT NOT NULL DEFAULT '',
  price          DOUBLE PRECISION NOT NULL DEFAULT 0,
  purchase_price DOUBLE PRECISION NOT NULL DEFAULT 0,
  unit           TEXT NOT NULL DEFAULT 'adet',
  stock          DOUBLE PRECISION NOT NULL DEFAULT 0,
  min_stock      DOUBLE PRECISION NOT NULL DEFAULT 5,
  image_urls     JSONB NOT NULL DEFAULT '[]',
  category       TEXT NOT NULL DEFAULT 'Genel',
  created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_by     INTEGER REFERENCES users(id),
  is_active      BOOLEAN NOT NULL DEFAULT true,
  metadata       JSONB
);

CREATE TABLE inventory (
  product_id     INTEGER PRIMARY KEY REFERENCES products(id) ON DELETE CASCADE,
  current_stock  DOUBLE PRECISION NOT NULL DEFAULT 0,
  minimum_stock  DOUBLE PRECISION NOT NULL DEFAULT 5,
  maximum_stock  DOUBLE PRECISION,
  location       TEXT NOT NULL DEFAULT 'Ana Depo',
  last_updated   TIMESTAMPTZ NOT NULL DEFAULT now(),
  last_updated_by INTEGER REFERENCES users(id),
  movements      JSONB NOT NULL DEFAULT '[]'
);

CREATE TABLE sales (
  id           SERIAL PRIMARY KEY,
  product_id   INTEGER REFERENCES products(id),
  product_name TEXT NOT NULL,
  quantity     DOUBLE PRECISION NOT NULL,
  unit_price   DOUBLE PRECISION NOT NULL,
  total_price  DOUBLE PRECISION NOT NULL,
  sale_date    TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_by   INTEGER REFERENCES users(id),
  credit_id    INTEGER,
  sale_type    TEXT NOT NULL DEFAULT 'cash', -- 'cash' | 'credit' | 'card'
  purchase_price DOUBLE PRECISION NOT NULL DEFAULT 0, -- satış anındaki alış fiyatı (kâr hesabı)
  status       TEXT NOT NULL DEFAULT 'completed', -- 'completed' | 'refunded'
  refunded_at  TIMESTAMPTZ,
  refund_reason TEXT,
  client_op_id TEXT
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_sales_client_op
  ON sales (created_by, client_op_id) WHERE client_op_id IS NOT NULL;

CREATE TABLE credits (
  id               SERIAL PRIMARY KEY,
  customer_name    TEXT NOT NULL,
  customer_surname TEXT NOT NULL DEFAULT '',
  customer_phone   TEXT NOT NULL DEFAULT '',
  items            JSONB NOT NULL DEFAULT '[]',
  total_amount     DOUBLE PRECISION NOT NULL,
  paid_amount      DOUBLE PRECISION NOT NULL DEFAULT 0,
  remaining_amount DOUBLE PRECISION NOT NULL DEFAULT 0,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
  due_date         TIMESTAMPTZ,
  status           TEXT NOT NULL DEFAULT 'active', -- 'active' | 'paid' | 'overdue'
  notes            TEXT NOT NULL DEFAULT '',
  created_by       INTEGER REFERENCES users(id),
  payments         JSONB NOT NULL DEFAULT '[]',
  client_op_id     TEXT
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_credits_client_op
  ON credits (created_by, client_op_id) WHERE client_op_id IS NOT NULL;

CREATE TABLE notes (
  id                SERIAL PRIMARY KEY,
  title             TEXT NOT NULL,
  content           TEXT NOT NULL DEFAULT '',
  created_at        TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at        TIMESTAMPTZ,
  color_value       BIGINT NOT NULL DEFAULT 4280391667, -- 0xFF2196F3
  created_by        INTEGER REFERENCES users(id),
  is_active         BOOLEAN NOT NULL DEFAULT true,
  reminder_datetime TIMESTAMPTZ,
  has_reminder      BOOLEAN NOT NULL DEFAULT false,
  repeat_type       TEXT NOT NULL DEFAULT 'none',
  custom_days       JSONB,
  notification_id   INTEGER
);

CREATE TABLE appointments (
  id               SERIAL PRIMARY KEY,
  business_id      INTEGER REFERENCES users(id),
  customer_name    TEXT NOT NULL,
  customer_phone   TEXT NOT NULL DEFAULT '',
  customer_email   TEXT,
  appointment_date TIMESTAMPTZ NOT NULL,
  status           TEXT NOT NULL DEFAULT 'pending', -- 'pending' | 'confirmed' | 'cancelled' | 'completed'
  notes            TEXT,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE favorites (
  user_id    INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  product_id INTEGER NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, product_id)
);

CREATE INDEX idx_products_active ON products (is_active);
CREATE INDEX idx_sales_product ON sales (product_id);
CREATE INDEX idx_credits_status ON credits (status);
CREATE INDEX idx_appointments_business ON appointments (business_id);
CREATE INDEX idx_sales_product_date ON sales (product_id, sale_date);
CREATE INDEX idx_sales_business_date ON sales (created_by, sale_date);
CREATE INDEX idx_products_low_stock
  ON products (created_by, is_active)
  WHERE stock <= min_stock;
