const express = require('express');
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { mapAppointment } = require('../helpers');

const router = express.Router();

// Bu kullanicinin isletmesinin randevulari
router.get('/', requireAuth, async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM appointments WHERE business_id=$1 ORDER BY appointment_date ASC',
      [req.user.id]
    );
    res.json(result.rows.map(mapAppointment));
  } catch (e) {
    console.error('appointments list error:', e);
    res.status(500).json({ error: 'Randevular yüklenirken hata oluştu' });
  }
});

// Randevu olustur (auth olmadan da calisabilir - musteri rezervasyonu)
router.post('/', async (req, res) => {
  try {
    const {
      businessId,
      customerName,
      customerPhone = '',
      customerEmail = null,
      appointmentDate,
      notes = null,
    } = req.body || {};

    if (!businessId || !customerName || !appointmentDate) {
      return res.status(400).json({ error: 'İşletme, müşteri adı ve tarih gerekli' });
    }

    const appointment = new Date(appointmentDate);
    if (isNaN(appointment.getTime())) {
      return res.status(400).json({ error: 'Geçersiz randevu tarihi' });
    }

    // İşletme kaydı var mı kontrol et
    const biz = await pool.query(
      'SELECT id FROM users WHERE id=$1 AND is_active=true',
      [Number(businessId)]
    );
    if (biz.rowCount === 0) {
      return res.status(400).json({ error: 'İşletme bulunamadı' });
    }

    // Aynı saat için çift randevu engelle (aynı işletme + pending/confirmed)
    const dup = await pool.query(
      `SELECT id FROM appointments
       WHERE business_id=$1
         AND status IN ('pending', 'confirmed')
         AND appointment_date = $2`,
      [Number(businessId), appointment]
    );
    if (dup.rowCount > 0) {
      return res.status(400).json({ error: 'Bu saat için randevu dolu' });
    }

    const result = await pool.query(
      `INSERT INTO appointments (business_id, customer_name, customer_phone, customer_email, appointment_date, status, notes, created_at)
       VALUES ($1,$2,$3,$4,$5,'pending',$6,now())
       RETURNING *`,
      [
        Number(businessId),
        customerName,
        customerPhone,
        customerEmail,
        appointment,
        notes,
      ]
    );
    res.status(201).json(mapAppointment(result.rows[0]));
  } catch (e) {
    console.error('appointment create error:', e);
    res.status(500).json({ error: 'Randevu eklenemedi' });
  }
});

// Durum guncelle
router.put('/:id/status', requireAuth, async (req, res) => {
  try {
    const { status } = req.body || {};
    const result = await pool.query(
      'UPDATE appointments SET status=$1 WHERE id=$2 AND business_id=$3 RETURNING *',
      [status, Number(req.params.id), req.user.id]
    );
    if (result.rowCount === 0) return res.status(404).json({ error: 'Randevu bulunamadı' });
    res.json(mapAppointment(result.rows[0]));
  } catch (e) {
    console.error('appointment status error:', e);
    res.status(500).json({ error: 'Randevu durumu güncellenemedi' });
  }
});

// Sil
router.delete('/:id', requireAuth, async (req, res) => {
  try {
    await pool.query(
      'DELETE FROM appointments WHERE id=$1 AND business_id=$2',
      [Number(req.params.id), req.user.id]
    );
    res.json({ success: true });
  } catch (e) {
    console.error('appointment delete error:', e);
    res.status(500).json({ error: 'Randevu silinemedi' });
  }
});

module.exports = router;
