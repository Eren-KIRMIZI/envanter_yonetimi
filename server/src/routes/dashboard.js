const express = require('express');
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { error } = require('../utils/errors');
const logger = require('../utils/logger');
const cache = require('../cache');

const router = express.Router();

// Dashboard özet verileri (ciro, kâr, stok değeri, kritik stok, top listeler)
// Okuma yolu isletme bazinda 30 sn cache'lenir; yazma islemleri (satis/veresiye)
// bu cache'i temizler (bkz. cache.invalidateBusiness). Kaynak veri PostgreSQL'dir.
const SUMMARY_TTL = 30;

router.get('/summary', requireAuth, async (req, res) => {
  const cacheKey = `dash:summary:${req.user.businessId}`;
  try {
    const cached = await cache.getJSON(cacheKey);
    if (cached) return res.json(cached);

    // Sorgular iki grupta calisir: tek request'in ayni anda cok fazla pool
    // baglantisi tutmasi buyuk veri setlerinde kuyruklanmaya yol aciyor
    // (olcek testinde dogrulandi). 4 + 5 olarak gruplanir.
    const [
      [today, month, lastMonth, stockValue],
      [lowStock, topProducts, topProfit, slowProducts, topCustomers],
    ] = await Promise.all([
      Promise.all([
        pool.query(
          `SELECT COALESCE(SUM(s.total_price),0)::float AS amount,
                  COUNT(*)::int AS count,
                  COALESCE(SUM(s.total_price - COALESCE(s.purchase_price, p.purchase_price, 0) * s.quantity),0)::float AS profit
           FROM sales s
           LEFT JOIN products p ON s.product_id = p.id
           WHERE s.sale_date >= date_trunc('day', now())
             AND s.status != 'refunded'
             AND s.created_by = $1`,
          [req.user.businessId]
        ),
        pool.query(
          `SELECT COALESCE(SUM(s.total_price),0)::float AS amount,
                  COUNT(*)::int AS count,
                  COALESCE(SUM(s.total_price - COALESCE(s.purchase_price, p.purchase_price, 0) * s.quantity),0)::float AS profit
           FROM sales s
           LEFT JOIN products p ON s.product_id = p.id
           WHERE s.sale_date >= date_trunc('month', now())
             AND s.status != 'refunded'
             AND s.created_by = $1`,
          [req.user.businessId]
        ),
        pool.query(
          `SELECT COALESCE(SUM(s.total_price),0)::float AS amount,
                  COUNT(*)::int AS count,
                  COALESCE(SUM(s.total_price - COALESCE(s.purchase_price, p.purchase_price, 0) * s.quantity),0)::float AS profit
           FROM sales s
           LEFT JOIN products p ON s.product_id = p.id
           WHERE s.sale_date >= date_trunc('month', now()) - interval '1 month'
             AND s.sale_date < date_trunc('month', now())
             AND s.status != 'refunded'
             AND s.created_by = $1`,
          [req.user.businessId]
        ),
        pool.query(
          `SELECT COALESCE(SUM(stock * purchase_price),0)::float AS value
           FROM products WHERE is_active = true AND created_by = $1`,
          [req.user.businessId]
        ),
      ]),
      Promise.all([
        pool.query(
          `SELECT p.id::text, p.name, p.unit, p.stock, p.min_stock, p.price,
                  COALESCE(s.sold_30, 0)::float AS sold_30
           FROM products p
           LEFT JOIN (
             SELECT s.product_id, SUM(s.quantity) AS sold_30
             FROM sales s
             WHERE s.sale_date >= date_trunc('day', now()) - interval '30 days'
               AND s.created_by = $1
             GROUP BY s.product_id
           ) s ON s.product_id = p.id
           WHERE p.is_active = true AND p.stock <= p.min_stock AND p.created_by = $1
           ORDER BY (p.stock::float / NULLIF(p.min_stock, 0)) ASC
           LIMIT 10`,
          [req.user.businessId]
        ),
        pool.query(
          `SELECT product_id::text, product_name,
                  SUM(quantity)::float AS quantity,
                  SUM(total_price)::float AS total
           FROM sales
           WHERE product_id IS NOT NULL
             AND sale_date >= date_trunc('day', now()) - interval '30 days'
             AND status != 'refunded'
             AND created_by = $1
           GROUP BY product_id, product_name
           ORDER BY quantity DESC
           LIMIT 5`,
          [req.user.businessId]
        ),
        pool.query(
          `SELECT s.product_id::text, s.product_name,
                  SUM(s.total_price - COALESCE(s.purchase_price, p.purchase_price, 0) * s.quantity)::float AS profit,
                  SUM(s.quantity)::float AS quantity
           FROM sales s
           LEFT JOIN products p ON s.product_id = p.id
           WHERE s.product_id IS NOT NULL
             AND s.sale_date >= date_trunc('day', now()) - interval '30 days'
             AND s.status != 'refunded'
             AND s.created_by = $1
           GROUP BY s.product_id, s.product_name
           ORDER BY profit DESC
           LIMIT 5`,
          [req.user.businessId]
        ),
        pool.query(
          `SELECT p.id::text, p.name, p.unit, p.stock, p.price, p.purchase_price
           FROM products p
           WHERE p.is_active = true
             AND p.created_by = $1
             AND NOT EXISTS (
               SELECT 1 FROM sales s
               WHERE s.product_id = p.id
                 AND s.sale_date >= date_trunc('day', now()) - interval '30 days'
             )
           ORDER BY p.stock DESC
           LIMIT 5`,
          [req.user.businessId]
        ),
        pool.query(
          `SELECT id::text, customer_name, customer_surname, customer_phone, remaining_amount::float
           FROM credits
           WHERE remaining_amount > 0 AND created_by = $1 AND is_active = true
           ORDER BY remaining_amount DESC
           LIMIT 5`,
          [req.user.businessId]
        ),
      ]),
    ]);

    const payload = {
      today: today.rows[0],
      month: month.rows[0],
      lastMonth: lastMonth.rows[0],
      stockValue: stockValue.rows[0].value,
      lowStock: lowStock.rows,
      topProducts: topProducts.rows,
      topProfitProducts: topProfit.rows,
      slowProducts: slowProducts.rows,
      topCustomers: topCustomers.rows,
    };
    await cache.setJSON(cacheKey, payload, SUMMARY_TTL);
    res.json(payload);
  } catch (e) {
    logger.error('dashboard summary error:', e);
    return error(res, 500, 'Dashboard verileri yüklenirken hata oluştu');
  }
});

module.exports = router;
