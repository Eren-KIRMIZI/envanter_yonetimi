const express = require('express');
const pool = require('../db');
const { mapUser } = require('../helpers');

const router = express.Router();

// Isletme listesi (randevu sayfasi icin)
router.get('/businesses', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT * FROM users
       WHERE is_active = true AND business_name IS NOT NULL AND business_name != ''
       ORDER BY business_name ASC`
    );
    res.json(result.rows.map(mapUser));
  } catch (e) {
    console.error('businesses list error:', e);
    res.status(500).json({ error: 'İşletmeler yüklenirken hata oluştu' });
  }
});

// Isletme detayi
router.get('/businesses/:id', async (req, res) => {
  try {
    const result = await pool.query('SELECT * FROM users WHERE id=$1', [
      Number(req.params.id),
    ]);
    if (result.rowCount === 0) return res.status(404).json({ error: 'İşletme bulunamadı' });
    res.json(mapUser(result.rows[0]));
  } catch (e) {
    console.error('business detail error:', e);
    res.status(500).json({ error: 'İşletme bilgisi yüklenirken hata oluştu' });
  }
});

module.exports = router;
