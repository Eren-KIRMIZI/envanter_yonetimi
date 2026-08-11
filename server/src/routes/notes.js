const express = require('express');
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { idParamValidator } = require('../middleware/validate');
const { mapNote } = require('../helpers');
const { error } = require('../utils/errors');
const { parsePagination, paginated } = require('../pagination');

const router = express.Router();

// :id tasiyan tum rotalarda id dogrulamasi (gecersiz id -> 404, sorguya girmeden)
router.param('id', idParamValidator());

router.get('/', requireAuth, async (req, res) => {
  try {
    const { paging, limit, page, offset } = parsePagination(req.query);
    const where = 'WHERE is_active = true AND created_by = $1';
    const args = [req.user.id];

    if (paging) {
      const [rows, count] = await Promise.all([
        pool.query(
          `SELECT * FROM notes ${where} ORDER BY created_at DESC, id DESC LIMIT $2 OFFSET $3`,
          [req.user.id, limit, offset]
        ),
        pool.query(`SELECT COUNT(*)::int AS total FROM notes ${where}`, args),
      ]);
      return res.json(paginated(rows.rows.map(mapNote), count.rows[0].total, page, limit));
    }

    const result = await pool.query(
      `SELECT * FROM notes ${where} ORDER BY created_at DESC, id DESC`,
      args
    );
    res.json(result.rows.map(mapNote));
  } catch (e) {
    console.error('notes list error:', e);
    return error(res, 500, 'Notlar yüklenirken hata oluştu');
  }
});

router.post('/', requireAuth, async (req, res) => {
  try {
    const {
      title,
      content = '',
      colorValue = 4280391667,
      reminderDateTime = null,
      hasReminder = false,
      repeatType = 'none',
      customDays = null,
      notificationId = null,
    } = req.body || {};

    if (!title) return error(res, 400, 'Başlık gerekli', 'validation_error');

    const result = await pool.query(
      `INSERT INTO notes (title, content, created_at, updated_at, color_value, created_by, is_active, reminder_datetime, has_reminder, repeat_type, custom_days, notification_id)
       VALUES ($1,$2,now(),null,$3,$4,true,$5,$6,$7,$8,$9)
       RETURNING *`,
      [
        title,
        content,
        colorValue,
        req.user.id,
        reminderDateTime ? new Date(reminderDateTime) : null,
        hasReminder,
        repeatType,
        customDays ? JSON.stringify(customDays) : null,
        notificationId != null ? notificationId : null,
      ]
    );
    res.status(201).json(mapNote(result.rows[0]));
  } catch (e) {
    console.error('note create error:', e);
    return error(res, 500, 'Not eklenirken hata oluştu');
  }
});

router.put('/:id', requireAuth, async (req, res) => {
  try {
    const id = Number(req.params.id);
    const {
      title,
      content,
      colorValue,
      reminderDateTime,
      hasReminder,
      repeatType,
      customDays,
      notificationId,
    } = req.body || {};

    const result = await pool.query(
      `UPDATE notes SET
         title=COALESCE($1, title),
         content=COALESCE($2, content),
         color_value=COALESCE($3, color_value),
         reminder_datetime=$4,
         has_reminder=COALESCE($5, has_reminder),
         repeat_type=COALESCE($6, repeat_type),
         custom_days=$7,
         notification_id=$8,
         updated_at=now()
       WHERE id=$9 AND is_active=true AND created_by=$10
       RETURNING *`,
      [
        title ?? null,
        content ?? null,
        colorValue ?? null,
        reminderDateTime !== undefined
          ? reminderDateTime
            ? new Date(reminderDateTime)
            : null
          : undefined,
        hasReminder ?? null,
        repeatType ?? null,
        customDays !== undefined ? (customDays ? JSON.stringify(customDays) : null) : undefined,
        notificationId !== undefined ? notificationId : undefined,
        id,
        req.user.id,
      ]
    );
    if (result.rowCount === 0) return error(res, 404, 'Not bulunamadı');
    res.json(mapNote(result.rows[0]));
  } catch (e) {
    console.error('note update error:', e);
    return error(res, 500, 'Not güncellenirken hata oluştu');
  }
});

router.delete('/:id', requireAuth, async (req, res) => {
  try {
    await pool.query(
      'UPDATE notes SET is_active=false, updated_at=now() WHERE id=$1 AND created_by=$2',
      [Number(req.params.id), req.user.id]
    );
    res.json({ success: true });
  } catch (e) {
    console.error('note delete error:', e);
    return error(res, 500, 'Not silinirken hata oluştu');
  }
});

module.exports = router;
