-- 002_add_query_indexes.sql
-- En cok kullanilan sorgu desenlerine gore ek indeksler.
-- - product vitrini: created_by + is_active, kategori filtreleri
-- - satis listeleri/istatistikler: sale_date + status, product_id + sale_date, iade kontrolu (credit_id)
-- - veresiye listesi: created_at siralama
-- - randevular: business_id + appointment_date (liste ve cakisma kontrolu)
-- - notlar: is_active + created_at siralama

CREATE INDEX IF NOT EXISTS idx_products_business ON products (created_by, is_active);
CREATE INDEX IF NOT EXISTS idx_products_category ON products (category);
CREATE INDEX IF NOT EXISTS idx_sales_date_status ON sales (sale_date, status);
CREATE INDEX IF NOT EXISTS idx_sales_product_date ON sales (product_id, sale_date);
CREATE INDEX IF NOT EXISTS idx_sales_credit ON sales (credit_id);
CREATE INDEX IF NOT EXISTS idx_credits_created ON credits (created_at);
CREATE INDEX IF NOT EXISTS idx_appointments_business_date ON appointments (business_id, appointment_date);
CREATE INDEX IF NOT EXISTS idx_notes_active_created ON notes (is_active, created_at);
