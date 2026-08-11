const express = require('express');
const pool = require('../db');
const { idParamValidator } = require('../middleware/validate');
const { mapUser, mapProduct } = require('../helpers');
const { error } = require('../utils/errors');
const cache = require('../cache');

const router = express.Router();

// Vitrin (public) verisi on binlerce kullanici tarafindan tekrar tekrar okunur;
// okuma yolu Redis/Memurai uzerinden 60 saniye cache'lenir. Yazma tarafi
// PostgreSQL'dir; urun degisimlerinde cache temizlenir (bkz. invalidateBusiness).

const PUBLIC_TTL = 60;

// :id tasiyan public rotalarda da id dogrulamasi (gecersiz id -> 404)
router.param('id', idParamValidator());

// Urun katalogu — tum isletmelerin aktif urunleri (public)
router.get('/products', async (req, res) => {
  const key = 'public:products';
  try {
    const cached = await cache.getJSON(key);
    if (cached) return res.json(cached);

    const result = await pool.query(
      'SELECT * FROM products WHERE is_active = true ORDER BY name ASC'
    );
    const payload = result.rows.map(mapProduct);
    await cache.setJSON(key, payload, PUBLIC_TTL);
    res.json(payload);
  } catch (e) {
    console.error('public products error:', e);
    return error(res, 500, 'Ürünler yüklenirken hata oluştu');
  }
});

// Isletme listesi (vitrin dizini; urun sayisi ve kategorileriyle birlikte)
router.get('/businesses', async (req, res) => {
  const key = 'public:businesses';
  try {
    const cached = await cache.getJSON(key);
    if (cached) return res.json(cached);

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
    const payload = result.rows.map((row) => ({
      ...mapUser(row),
      productCount: row.product_count,
      categories: row.categories || [],
    }));
    await cache.setJSON(key, payload, PUBLIC_TTL);
    res.json(payload);
  } catch (e) {
    console.error('businesses list error:', e);
    return error(res, 500, 'İşletmeler yüklenirken hata oluştu');
  }
});

// Isletme detayi
router.get('/businesses/:id', async (req, res) => {
  const id = Number(req.params.id);
  const key = `public:business:${id}`;
  try {
    const cached = await cache.getJSON(key);
    if (cached) return res.json(cached);

    const result = await pool.query('SELECT * FROM users WHERE id=$1', [id]);
    if (result.rowCount === 0) return error(res, 404, 'İşletme bulunamadı');
    const payload = mapUser(result.rows[0]);
    await cache.setJSON(key, payload, PUBLIC_TTL);
    res.json(payload);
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
    const key = `public:business:${id}:products:q:${q}:cat:${category}`;

    const cached = await cache.getJSON(key);
    if (cached) return res.json(cached);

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
    const payload = result.rows.map(mapProduct);
    await cache.setJSON(key, payload, PUBLIC_TTL);
    res.json(payload);
  } catch (e) {
    console.error('business products error:', e);
    return error(res, 500, 'İşletme ürünleri yüklenirken hata oluştu');
  }
});

module.exports = router;
