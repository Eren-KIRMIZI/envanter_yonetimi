const express = require('express');
const pool = require('../db');
const { mapUser, mapProduct } = require('../helpers');
const { error } = require('../utils/errors');

const router = express.Router();

// Vitrin kataloğu — tüm işletmelerin aktif ürünleri (public; kullanıcıya özel
// envanter artık GET /api/products altında authenticate + created_by filtreli)
router.get('/products', async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM products WHERE is_active = true ORDER BY name ASC'
    );
    res.json(result.rows.map(mapProduct));
  } catch (e) {
    console.error('public products error:', e);
    return error(res, 500, 'Ürünler yüklenirken hata oluştu');
  }
});

// Isletme listesi (vitrin dizini; ürün sayısı ve kategorileriyle birlikte)
router.get('/businesses', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT u.*,
              COALESCE(p.product_count, 0)::int AS product_count,
              COALESCE(p.categories, '[]'::json) AS categories
       FROM users u
       LEFT JOIN (
         SELECT created_by,
                COUNT(*)::int AS product_count,
                json_agg(DISTINCT category) FILTER (
                  WHERE category IS NOT NULL AND category != ''
                ) AS categories
         FROM products
         WHERE is_active = true
         GROUP BY created_by
       ) p ON p.created_by = u.id
       WHERE u.is_active = true AND u.business_name IS NOT NULL AND u.business_name != ''
       ORDER BY product_count DESC, u.business_name ASC`
    );
    res.json(
      result.rows.map((row) => ({
        ...mapUser(row),
        productCount: row.product_count,
        categories: row.categories || [],
      }))
    );
  } catch (e) {
    console.error('businesses list error:', e);
    return error(res, 500, 'İşletmeler yüklenirken hata oluştu');
  }
});

// Isletme detayi
router.get('/businesses/:id', async (req, res) => {
  try {
    const result = await pool.query('SELECT * FROM users WHERE id=$1', [
      Number(req.params.id),
    ]);
    if (result.rowCount === 0) return error(res, 404, 'İşletme bulunamadı');
    res.json(mapUser(result.rows[0]));
  } catch (e) {
    console.error('business detail error:', e);
    return error(res, 500, 'İşletme bilgisi yüklenirken hata oluştu');
  }
});

// Isletmeye ait urunler (vitrin) — q ve category filtreleri destekli
router.get('/businesses/:id/products', async (req, res) => {
  try {
    const id = Number(req.params.id);
    const q = String(req.query.q || '').trim();
    const category = String(req.query.category || '').trim();

    const params = [id];
    let cond = 'created_by=$1 AND is_active=true';
    if (q) {
      params.push(`%${q}%`);
      const n = params.length;
      cond += ` AND (name ILIKE $${n} OR brand ILIKE $${n} OR barcode ILIKE $${n} OR sku ILIKE $${n})`;
    }
    if (category) {
      params.push(category);
      cond += ` AND category=$${params.length}`;
    }

    const result = await pool.query(
      `SELECT * FROM products WHERE ${cond} ORDER BY name ASC LIMIT 300`,
      params
    );
    res.json(result.rows.map(mapProduct));
  } catch (e) {
    console.error('business products error:', e);
    return error(res, 500, 'İşletme ürünleri yüklenirken hata oluştu');
  }
});

module.exports = router;
