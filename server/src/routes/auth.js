const express = require('express');
const bcrypt = require('bcryptjs');
const pool = require('../db');
const { signToken, requireAuth } = require('../middleware/auth');
const { mapUser } = require('../helpers');

const router = express.Router();

router.post('/register', async (req, res) => {
  try {
    const { email, password, name, businessName } = req.body || {};
    if (!email || !password) {
      return res.status(400).json({ error: 'Email ve şifre gerekli' });
    }
    if (String(password).length < 6) {
      return res.status(400).json({ error: 'Şifre çok zayıf. En az 6 karakter olmalıdır.' });
    }

    const normalized = String(email).toLowerCase().trim();
    const existing = await pool.query('SELECT id FROM users WHERE email = $1', [normalized]);
    if (existing.rowCount > 0) {
      return res.status(400).json({ error: 'Bu email adresi zaten kullanımda.' });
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
    console.error('register error:', e);
    res.status(500).json({ error: 'Kayıt işlemi sırasında hata oluştu' });
  }
});

router.post('/login', async (req, res) => {
  try {
    const { email, password } = req.body || {};
    const normalized = String(email || '').toLowerCase().trim();
    const result = await pool.query('SELECT * FROM users WHERE email = $1', [normalized]);
    if (result.rowCount === 0) {
      return res.status(401).json({ error: 'Bu email adresi ile kayıtlı kullanıcı bulunamadı.' });
    }
    const row = result.rows[0];
    const ok = await bcrypt.compare(String(password || ''), row.password_hash);
    if (!ok) {
      return res.status(401).json({ error: 'Hatalı şifre girdiniz.' });
    }
    if (!row.is_active) {
      return res.status(403).json({ error: 'Hesap devre dışı bırakılmış.' });
    }
    await pool.query('UPDATE users SET last_login_at = now() WHERE id = $1', [row.id]);
    const updated = await pool.query('SELECT * FROM users WHERE id = $1', [row.id]);
    const user = mapUser(updated.rows[0]);
    const token = signToken(row);
    res.json({ token, user });
  } catch (e) {
    console.error('login error:', e);
    res.status(500).json({ error: 'Giriş yapılırken hata oluştu' });
  }
});

router.get('/me', requireAuth, async (req, res) => {
  try {
    const result = await pool.query('SELECT * FROM users WHERE id = $1', [req.user.id]);
    if (result.rowCount === 0) return res.status(404).json({ error: 'Kullanıcı bulunamadı' });
    res.json({ user: mapUser(result.rows[0]) });
  } catch (e) {
    console.error('me error:', e);
    res.status(500).json({ error: 'Kullanıcı bilgileri yüklenirken hata oluştu' });
  }
});

router.post('/change-password', requireAuth, async (req, res) => {
  try {
    const { currentPassword, newPassword } = req.body || {};
    if (!newPassword || String(newPassword).length < 6) {
      return res.status(400).json({ error: 'Şifre çok zayıf. En az 6 karakter olmalıdır.' });
    }
    const result = await pool.query('SELECT password_hash FROM users WHERE id = $1', [req.user.id]);
    const ok = await bcrypt.compare(String(currentPassword || ''), result.rows[0].password_hash);
    if (!ok) return res.status(401).json({ error: 'Mevcut şifre hatalı.' });
    const hash = await bcrypt.hash(String(newPassword), 10);
    await pool.query('UPDATE users SET password_hash = $1 WHERE id = $2', [hash, req.user.id]);
    res.json({ success: true });
  } catch (e) {
    console.error('change-password error:', e);
    res.status(500).json({ error: 'Şifre güncellenirken hata oluştu' });
  }
});

router.post('/change-email', requireAuth, async (req, res) => {
  try {
    const { newEmail, password } = req.body || {};
    if (!newEmail) return res.status(400).json({ error: 'Yeni email gerekli' });
    const result = await pool.query('SELECT password_hash FROM users WHERE id = $1', [req.user.id]);
    const ok = await bcrypt.compare(String(password || ''), result.rows[0].password_hash);
    if (!ok) return res.status(401).json({ error: 'Hatalı şifre girdiniz.' });

    const normalized = String(newEmail).toLowerCase().trim();
    const exists = await pool.query('SELECT id FROM users WHERE email = $1 AND id <> $2', [
      normalized,
      req.user.id,
    ]);
    if (exists.rowCount > 0) {
      return res.status(400).json({ error: 'Bu email adresi zaten kullanımda.' });
    }

    await pool.query('UPDATE users SET email = $1 WHERE id = $2', [normalized, req.user.id]);
    const updated = await pool.query('SELECT * FROM users WHERE id = $1', [req.user.id]);
    res.json({ user: mapUser(updated.rows[0]) });
  } catch (e) {
    console.error('change-email error:', e);
    res.status(500).json({ error: 'E-posta güncellenirken hata oluştu' });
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
      return res.status(400).json({ error: 'Güncellenecek bilgi bulunamadı' });
    }
    vals.push(req.user.id);
    await pool.query(`UPDATE users SET ${sets.join(', ')} WHERE id = $${vals.length}`, vals);
    const updated = await pool.query('SELECT * FROM users WHERE id = $1', [req.user.id]);
    res.json({ user: mapUser(updated.rows[0]) });
  } catch (e) {
    console.error('profile error:', e);
    res.status(500).json({ error: 'Profil güncellenirken hata oluştu' });
  }
});

module.exports = router;
