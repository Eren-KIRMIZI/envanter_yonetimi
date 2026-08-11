const express = require('express');
const bcrypt = require('bcryptjs');
const crypto = require('crypto');
const pool = require('../db');
const { signToken, generateRefreshToken, requireAuth } = require('../middleware/auth');
const { mapUser } = require('../helpers');
const { error } = require('../utils/errors');
const logger = require('../utils/logger');

const router = express.Router();

async function createAndStoreRefreshToken(userId) {
  const token = generateRefreshToken();
  const hash = crypto.createHash('sha256').update(token).digest('hex');
  await pool.query(
    'INSERT INTO refresh_tokens (user_id, token_hash, expires_at) VALUES ($1, $2, now() + interval \'7 days\')',
    [userId, hash]
  );
  return token;
}

/**
 * @swagger
 * tags:
 *   - name: Auth
 *     description: Kimlik doğrulama ve oturum yönetimi
 *   - name: Products
 *     description: Ürün yönetimi (CRUD, stok)
 *   - name: Sales
 *     description: Satış kayıtları
 *   - name: Credits
 *     description: Veresiye / alacak yönetimi
 *   - name: Employees
 *     description: Çalışan yönetimi (sadece işletme sahibi)
 *   - name: Dashboard
 *     description: İşletme özet istatistikleri
 */

/**
 * @swagger
 * /auth/register:
 *   post:
 *     tags: [Auth]
 *     summary: Yeni işletme hesabı oluştur
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required: [email, password, name]
 *             properties:
 *               email:
 *                 type: string
 *               password:
 *                 type: string
 *                 minLength: 6
 *               name:
 *                 type: string
 *               businessName:
 *                 type: string
 *     responses:
 *       201:
 *         description: Kayıt başarılı
 *       400:
 *         description: Geçersiz istek
 */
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
    const refreshToken = await createAndStoreRefreshToken(result.rows[0].id);
    res.json({ token, refreshToken, user });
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
    const refreshToken = await createAndStoreRefreshToken(row.id);
    res.json({ token, refreshToken, user });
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

router.post('/refresh', async (req, res) => {
  try {
    const { refreshToken } = req.body || {};
    if (!refreshToken) return error(res, 400, 'Refresh token gerekli', 'validation_error');
    
    const hash = crypto.createHash('sha256').update(String(refreshToken)).digest('hex');
    const result = await pool.query('SELECT * FROM refresh_tokens WHERE token_hash = $1', [hash]);
    
    if (result.rowCount === 0) {
      return error(res, 401, 'Geçersiz refresh token', 'invalid_token');
    }
    const tokenData = result.rows[0];
    if (new Date() > new Date(tokenData.expires_at)) {
      await pool.query('DELETE FROM refresh_tokens WHERE id = $1', [tokenData.id]);
      return error(res, 401, 'Refresh token süresi dolmuş', 'expired_token');
    }
    
    const userResult = await pool.query('SELECT * FROM users WHERE id = $1 AND is_active = true', [tokenData.user_id]);
    if (userResult.rowCount === 0) {
      return error(res, 401, 'Kullanıcı bulunamadı veya pasif', 'invalid_user');
    }
    
    const user = userResult.rows[0];
    const newToken = signToken(user);
    const newRefreshToken = await createAndStoreRefreshToken(user.id);
    
    // Eski token'i sil (rotation)
    await pool.query('DELETE FROM refresh_tokens WHERE id = $1', [tokenData.id]);
    
    res.json({ token: newToken, refreshToken: newRefreshToken, user: mapUser(user) });
  } catch (e) {
    logger.error('refresh error', e);
    return error(res, 500, 'Token yenilenirken hata oluştu');
  }
});

router.post('/logout', requireAuth, async (req, res) => {
  try {
    const { refreshToken } = req.body || {};
    if (refreshToken) {
      const hash = crypto.createHash('sha256').update(String(refreshToken)).digest('hex');
      await pool.query('DELETE FROM refresh_tokens WHERE token_hash = $1', [hash]);
    }
    res.json({ success: true });
  } catch (e) {
    logger.error('logout error', e);
    return error(res, 500, 'Çıkış yapılırken hata oluştu');
  }
});

router.post('/forgot-password', async (req, res) => {
  try {
    const { email } = req.body || {};
    if (!email) return error(res, 400, 'Email gerekli', 'validation_error');
    
    const normalized = String(email).toLowerCase().trim();
    const result = await pool.query('SELECT id FROM users WHERE email = $1', [normalized]);
    
    if (result.rowCount > 0) {
      const userId = result.rows[0].id;
      // Basit 6 haneli kod
      const code = Math.floor(100000 + Math.random() * 900000).toString();
      await pool.query(
        'INSERT INTO password_resets (user_id, code, expires_at) VALUES ($1, $2, now() + interval \'1 hour\')',
        [userId, code]
      );
      // Demo mod: E-posta atmak yerine direkt yanıt döneriz
      return res.json({ success: true, demoCode: code, message: 'Şifre sıfırlama kodu oluşturuldu (Demo mod)' });
    }
    
    // Güvenlik: Kullanıcı olmasa da başarılı dönmeli (user enumeration attack önleme)
    res.json({ success: true, message: 'Şifre sıfırlama talebi alındı' });
  } catch (e) {
    logger.error('forgot-password error', e);
    return error(res, 500, 'İşlem sırasında hata oluştu');
  }
});

router.post('/reset-password', async (req, res) => {
  try {
    const { code, newPassword } = req.body || {};
    if (!code || !newPassword) return error(res, 400, 'Kod ve yeni şifre gerekli', 'validation_error');
    
    if (String(newPassword).length < 6) {
      return error(res, 400, 'Şifre çok zayıf. En az 6 karakter olmalıdır.', 'weak_password');
    }
    
    const result = await pool.query(
      'SELECT * FROM password_resets WHERE code = $1 AND used = false AND expires_at > now()',
      [String(code)]
    );
    
    if (result.rowCount === 0) {
      return error(res, 400, 'Geçersiz veya süresi dolmuş kod.', 'invalid_code');
    }
    
    const resetData = result.rows[0];
    const hash = await bcrypt.hash(String(newPassword), 10);
    
    await pool.query('UPDATE users SET password_hash = $1 WHERE id = $2', [hash, resetData.user_id]);
    await pool.query('UPDATE password_resets SET used = true WHERE id = $1', [resetData.id]);
    // Tüm oturumları sonlandır (güvenlik için)
    await pool.query('DELETE FROM refresh_tokens WHERE user_id = $1', [resetData.user_id]);
    
    res.json({ success: true });
  } catch (e) {
    logger.error('reset-password error', e);
    return error(res, 500, 'Şifre sıfırlanırken hata oluştu');
  }
});

module.exports = router;
