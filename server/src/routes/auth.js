const express = require('express');
const bcrypt = require('bcryptjs');
const pool = require('../db');
const { signToken, requireAuth } = require('../middleware/auth');
const { mapUser } = require('../helpers');
const { error } = require('../utils/errors');
const logger = require('../utils/logger');

const router = express.Router();

router.post('/register', async (req, res) => {
  try {
    const { email, password, name, businessName } = req.body || {};
    if (!email || !password) {
      return error(res, 400, 'Email ve şifre gerekli', 'validation_error');
    }
    if (String(password).length < 6) {
      return error(res, 400, 'Şifre çok zayıf. En az 6 karakter olmalıdır.', 'weak_password');
    }

    const normalized = String(email).toLowerCase().trim();
    const existing = await pool.query('SELECT id FROM users WHERE email = $1', [normalized]);
    if (existing.rowCount > 0) {
      return error(res, 400, 'Bu email adresi zaten kullanımda.', 'email_exists');
    }

    const hash = await bcrypt.hash(String(password), 10);
    const result = await pool.query(
      `INSERT INTO users (email, password_hash, name, role, business_name, is_active, created_at, last_login_at)
       VALUES ($1, $2, $3, 'admin', $4, true, now(), now())
       RETURNING *`,
      [normalized, hash, name || '', businessName || null]
    );
    const user = mapUser(result.rows[0]);
    const token = signToken(result.rows[0]);
    res.json({ token, user });
  } catch (e) {
    logger.error('register error', e);
    return error(res, 500, 'Kayıt işlemi sırasında hata oluştu');
  }
});

router.post('/login', async (req, res) => {
  try {
    const { email, password } = req.body || {};
    const normalized = String(email || '').toLowerCase().trim();
    const result = await pool.query('SELECT * FROM users WHERE email = $1', [normalized]);
    if (result.rowCount === 0) {
      // Kullanici var/yok ayrimini sizdirmamak icin ayni genel mesaj.
      return error(res, 401, 'Geçersiz email veya şifre.', 'invalid_credentials');
    }
    const row = result.rows[0];
    const ok = await bcrypt.compare(String(password || ''), row.password_hash);
    if (!ok) {
      return error(res, 401, 'Geçersiz email veya şifre.', 'invalid_credentials');
    }
    if (!row.is_active) {
      return error(res, 403, 'Hesap devre dışı bırakılmış.', 'account_disabled');
    }
    await pool.query('UPDATE users SET last_login_at = now() WHERE id = $1', [row.id]);
    const updated = await pool.query('SELECT * FROM users WHERE id = $1', [row.id]);
    const user = mapUser(updated.rows[0]);
    const token = signToken(row);
    res.json({ token, user });
  } catch (e) {
    logger.error('login error', e);
    return error(res, 500, 'Giriş yapılırken hata oluştu');
  }
});

router.get('/me', requireAuth, async (req, res) => {
  try {
    const result = await pool.query('SELECT * FROM users WHERE id = $1', [req.user.id]);
    if (result.rowCount === 0) return error(res, 404, 'Kullanıcı bulunamadı');
    res.json({ user: mapUser(result.rows[0]) });
  } catch (e) {
    logger.error('me error', e);
    return error(res, 500, 'Kullanıcı bilgileri yüklenirken hata oluştu');
  }
});

router.post('/change-password', requireAuth, async (req, res) => {
  try {
    const { currentPassword, newPassword } = req.body || {};
    if (!newPassword || String(newPassword).length < 6) {
      return error(res, 400, 'Şifre çok zayıf. En az 6 karakter olmalıdır.', 'weak_password');
    }
    const result = await pool.query('SELECT password_hash FROM users WHERE id = $1', [req.user.id]);
    const ok = await bcrypt.compare(String(currentPassword || ''), result.rows[0].password_hash);
    if (!ok) return error(res, 401, 'Mevcut şifre hatalı.', 'invalid_current_password');
    const hash = await bcrypt.hash(String(newPassword), 10);
    await pool.query('UPDATE users SET password_hash = $1 WHERE id = $2', [hash, req.user.id]);
    res.json({ success: true });
  } catch (e) {
    logger.error('change-password error', e);
    return error(res, 500, 'Şifre güncellenirken hata oluştu');
  }
});

router.post('/change-email', requireAuth, async (req, res) => {
  try {
    const { newEmail, password } = req.body || {};
    if (!newEmail) return error(res, 400, 'Yeni email gerekli', 'validation_error');
    const result = await pool.query('SELECT password_hash FROM users WHERE id = $1', [req.user.id]);
    const ok = await bcrypt.compare(String(password || ''), result.rows[0].password_hash);
    if (!ok) return error(res, 401, 'Hatalı şifre girdiniz.', 'invalid_credentials');

    const normalized = String(newEmail).toLowerCase().trim();
    const exists = await pool.query('SELECT id FROM users WHERE email = $1 AND id <> $2', [
      normalized,
      req.user.id,
    ]);
    if (exists.rowCount > 0) {
      return error(res, 400, 'Bu email adresi zaten kullanımda.', 'email_exists');
    }

    await pool.query('UPDATE users SET email = $1 WHERE id = $2', [normalized, req.user.id]);
    const updated = await pool.query('SELECT * FROM users WHERE id = $1', [req.user.id]);
    res.json({ user: mapUser(updated.rows[0]) });
  } catch (e) {
    logger.error('change-email error', e);
    return error(res, 500, 'E-posta güncellenirken hata oluştu');
  }
});

router.put('/profile', requireAuth, async (req, res) => {
  try {
    const { name, businessName, phone } = req.body || {};
    const sets = [];
    const vals = [];
    if (name !== undefined) {
      vals.push(name);
      sets.push(`name = $${vals.length}`);
    }
    if (businessName !== undefined) {
      vals.push(businessName ? businessName : null);
      sets.push(`business_name = $${vals.length}`);
    }
    if (phone !== undefined) {
      vals.push(phone ? phone : null);
      sets.push(`phone = $${vals.length}`);
    }
    if (sets.length === 0) {
      return error(res, 400, 'Güncellenecek bilgi bulunamadı', 'validation_error');
    }
    vals.push(req.user.id);
    await pool.query(`UPDATE users SET ${sets.join(', ')} WHERE id = $${vals.length}`, vals);
    const updated = await pool.query('SELECT * FROM users WHERE id = $1', [req.user.id]);
    res.json({ user: mapUser(updated.rows[0]) });
  } catch (e) {
    logger.error('profile error', e);
    return error(res, 500, 'Profil güncellenirken hata oluştu');
  }
});

module.exports = router;
