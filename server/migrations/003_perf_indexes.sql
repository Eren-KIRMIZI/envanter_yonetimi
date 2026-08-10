-- 003_perf_indexes.sql
-- Performans iyilestirmeleri: okuma yolu indeksleri.
-- - kendi urun listesi: created_by + is_active + name (ORDER BY name ASC)
-- - kritik stok: created_by + is_active + stock
-- - veresiye listesi: created_by + created_at (ORDER BY created_at DESC)
-- - satis listesi / donem istatistikleri: created_by + sale_date
-- - urun istatistikleri: created_by + product_id + sale_date
-- - ilike '%...%' aramalari icin pg_trgm GIN indeksleri (ad/marka/barkod/sku)

CREATE EXTENSION IF NOT EXISTS pg_trgm;

CREATE INDEX IF NOT EXISTS idx_products_business_name ON products (created_by, is_active, name);
CREATE INDEX IF NOT EXISTS idx_products_business_stock ON products (created_by, is_active, stock);
CREATE INDEX IF NOT EXISTS idx_credits_business_created ON credits (created_by, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_sales_business_date ON sales (created_by, sale_date DESC);
CREATE INDEX IF NOT EXISTS idx_sales_business_product_date ON sales (created_by, product_id, sale_date);

CREATE INDEX IF NOT EXISTS idx_products_name_trgm ON products USING gin (name gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_products_brand_trgm ON products USING gin (brand gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_products_barcode_trgm ON products USING gin (barcode gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_products_sku_trgm ON products USING gin (sku gin_trgm_ops);
