const express = require('express');
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { idParamValidator } = require('../middleware/validate');
const { error } = require('../utils/errors');

const router = express.Router();

// :productId tasiyan rotalarda id dogrulamasi (gecersiz id -> 404)
router.param('productId', idParamValidator());

// Kullanicinin favori urunleri
router.get('/', requireAuth, async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT product_id, created_at FROM favorites WHERE user_id=$1 ORDER BY created_at DESC`,
      [req.user.id]
    );
    res.json(result.rows.map((r) => String(r.product_id)));
  } catch (e) {
    console.error('favorites list error:', e);
    return error(res, 500, 'Favoriler yüklenirken hata oluştu');
  }
});

// Favoriye ekle (yalnizca kendi aktif urunleri; baska isletmenin urunu reddedilir)
router.post('/:productId', requireAuth, async (req, res) => {
  try {
    const pid = Number(req.params.productId);
    if (!Number.isFinite(pid) || pid <= 0) {
      return error(res, 404, 'Ürün bulunamadı');
    }
    // Sahiplik kontrolu: olmayan ve baskasina ait urun ayni 404'u alir (oracle yok).
    const prod = await pool.query(
      'SELECT id FROM products WHERE id=$1 AND is_active=true AND created_by=$2',
      [pid, req.user.id]
    );
    if (prod.rowCount === 0) {
      return error(res, 404, 'Ürün bulunamadı');
    }
    await pool.query(
      'INSERT INTO favorites (user_id, product_id) VALUES ($1,$2) ON CONFLICT DO NOTHING',
      [req.user.id, pid]
    );
    res.json({ success: true });
  } catch (e) {
    console.error('favorite add error:', e);
    return error(res, 500, 'Favoriye eklenirken hata oluştu');
  }
});

// Favoriden cikar
router.delete('/:productId', requireAuth, async (req, res) => {
  try {
    await pool.query(
      'DELETE FROM favorites WHERE user_id=$1 AND product_id=$2',
      [req.user.id, Number(req.params.productId)]
    );
    res.json({ success: true });
  } catch (e) {
    console.error('favorite remove error:', e);
    return error(res, 500, 'Favoriden çıkarılırken hata oluştu');
  }
});

module.exports = router;
