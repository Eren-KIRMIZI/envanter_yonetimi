const express = require('express');
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { idParamValidator } = require('../middleware/validate');
const { mapAppointment } = require('../helpers');
const { error } = require('../utils/errors');
const { parsePagination, paginated } = require('../pagination');

const router = express.Router();

// :id tasiyan tum rotalarda id dogrulamasi (gecersiz id -> 404, sorguya girmeden)
router.param('id', idParamValidator());

// Bu kullanicinin isletmesinin randevulari
router.get('/', requireAuth, async (req, res) => {
  try {
    const { paging, limit, page, offset } = parsePagination(req.query);
    const where = 'WHERE business_id = $1';
    const args = [req.user.id];

    if (paging) {
      const [rows, count] = await Promise.all([
        pool.query(
          `SELECT * FROM appointments ${where} ORDER BY appointment_date ASC LIMIT $2 OFFSET $3`,
          [req.user.id, limit, offset]
        ),
        pool.query(`SELECT COUNT(*)::int AS total FROM appointments ${where}`, args),
      ]);
      return res.json(paginated(rows.rows.map(mapAppointment), count.rows[0].total, page, limit));
    }

    const result = await pool.query(
      `SELECT * FROM appointments ${where} ORDER BY appointment_date ASC`,
      args
    );
    res.json(result.rows.map(mapAppointment));
  } catch (e) {
    console.error('appointments list error:', e);
    return error(res, 500, 'Randevular yüklenirken hata oluştu');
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
      return error(res, 400, 'İşletme, müşteri adı ve tarih gerekli', 'validation_error');
    }

    const appointment = new Date(appointmentDate);
    if (isNaN(appointment.getTime())) {
      return error(res, 400, 'Geçersiz randevu tarihi', 'invalid_date');
    }

    // İşletme kaydı var mı kontrol et
    const biz = await pool.query(
      'SELECT id FROM users WHERE id=$1 AND is_active=true',
      [Number(businessId)]
    );
    if (biz.rowCount === 0) {
      return error(res, 400, 'İşletme bulunamadı', 'business_not_found');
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
      return error(res, 400, 'Bu saat için randevu dolu', 'appointment_slot_full');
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
    return error(res, 500, 'Randevu eklenemedi');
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
    if (result.rowCount === 0) return error(res, 404, 'Randevu bulunamadı');
    res.json(mapAppointment(result.rows[0]));
  } catch (e) {
    console.error('appointment status error:', e);
    return error(res, 500, 'Randevu durumu güncellenemedi');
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
    return error(res, 500, 'Randevu silinemedi');
  }
});

module.exports = router;
