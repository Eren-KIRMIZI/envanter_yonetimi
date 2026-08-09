const express = require('express');
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { mapNote } = require('../helpers');

const router = express.Router();

router.get('/', requireAuth, async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT * FROM notes WHERE is_active = true ORDER BY created_at DESC, id DESC`
    );
    res.json(result.rows.map(mapNote));
  } catch (e) {
    console.error('notes list error:', e);
    res.status(500).json({ error: 'Notlar yüklenirken hata oluştu' });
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

    if (!title) return res.status(400).json({ error: 'Başlık gerekli' });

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
    res.status(500).json({ error: 'Not eklenirken hata oluştu' });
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
       WHERE id=$9 AND is_active=true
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
      ]
    );
    if (result.rowCount === 0) return res.status(404).json({ error: 'Not bulunamadı' });
    res.json(mapNote(result.rows[0]));
  } catch (e) {
    console.error('note update error:', e);
    res.status(500).json({ error: 'Not güncellenirken hata oluştu' });
  }
});

router.delete('/:id', requireAuth, async (req, res) => {
  try {
    await pool.query(
      'UPDATE notes SET is_active=false, updated_at=now() WHERE id=$1',
      [Number(req.params.id)]
    );
    res.json({ success: true });
  } catch (e) {
    console.error('note delete error:', e);
    res.status(500).json({ error: 'Not silinirken hata oluştu' });
  }
});

module.exports = router;
