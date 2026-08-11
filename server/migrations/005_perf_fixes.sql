-- Olcek testleriyle tespit edilen performans duzeltmeleri.
--
-- 1) sales.product_id tek basina indexsizdi (mevcut composite index created_by
--    ile basliyordu). Dashboard'daki "30 gundur satilmayan" sorgusu
--    NOT EXISTS (SELECT 1 FROM sales WHERE product_id = p.id) ile her urun
--    icin tum satislari tarayarak 10K urun + 100K satis senaryosunda
--    dashboard'u ~40s'ye dusuruyordu. (product_id, sale_date) index'i hem bu
--    sorguyu hem urun istatistiklerini hizlandirir.
CREATE INDEX IF NOT EXISTS idx_sales_product_date ON sales (product_id, sale_date);

-- 2) Kritik stok sorgusu (p.stock <= p.min_stock) iki sutunu karsilastirdigi
--    icin stock index'i kullanilamiyordu (Seq Scan). Bu kosulu yakalayan
--    kismi index ile sorgu Index/Bitmap scan'e doner.
CREATE INDEX IF NOT EXISTS idx_products_low_stock
  ON products (created_by, is_active)
  WHERE stock <= min_stock;

-- 3) Tarih penceresi sorgulari (bugun/ay/aylik-ciro/30-gun top listeler) yalniz
--    created_by esitligi sonrasi sale_date range'i kullanamadigindan isletmenin
--    tum satislarini tarayiyordu. (created_by, sale_date) ile pencere taramasi
--    yalnizca ilgili zaman araligina iner.
CREATE INDEX IF NOT EXISTS idx_sales_business_date ON sales (created_by, sale_date);
