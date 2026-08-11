-- 004_add_client_op_id.sql
-- Çevrimdışı kuyruk ve tekrarlanan istekler için idempotency anahtarı.
-- Aynı client_op_id aynı işletme için yalnızca bir kez işlenir; kuyruk
-- retry'lari ve çoklu cihaz aynı isteği iki kez gönderirse ikinci istek
-- mevcut kaydı döner (çift işlem, çift stok düşümü engellenir).

ALTER TABLE sales ADD COLUMN IF NOT EXISTS client_op_id TEXT;
CREATE UNIQUE INDEX IF NOT EXISTS idx_sales_client_op
  ON sales (created_by, client_op_id) WHERE client_op_id IS NOT NULL;

ALTER TABLE credits ADD COLUMN IF NOT EXISTS client_op_id TEXT;
CREATE UNIQUE INDEX IF NOT EXISTS idx_credits_client_op
  ON credits (created_by, client_op_id) WHERE client_op_id IS NOT NULL;
