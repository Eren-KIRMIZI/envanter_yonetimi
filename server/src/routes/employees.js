const express = require('express');
const bcrypt = require('bcryptjs');
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { idParamValidator } = require('../middleware/validate');
const { mapUser } = require('../helpers');
const { error } = require('../utils/errors');
const logger = require('../utils/logger');
const cache = require('../cache');

const router = express.Router();

router.param('id', idParamValidator());

// Sadece işletme sahipleri çalışan yönetimi yapabilir
const requireOwner = (req, res, next) => {
  if (req.user.role !== 'admin' || req.user.employerId != null) {
    return error(res, 403, 'Bu işlem için işletme sahibi yetkisi gerekiyor', 'forbidden');
  }
  next();
};

// Tüm çalışanları listele
router.get('/', requireAuth, requireOwner, async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM users WHERE employer_id = $1 ORDER BY created_at DESC',
      [req.user.id]
    );
    res.json(result.rows.map(mapUser));
  } catch (e) {
    logger.error('employees list error:', e);
    return error(res, 500, 'Çalışanlar yüklenirken hata oluştu');
  }
});

// Yeni çalışan ekle
router.post('/', requireAuth, requireOwner, async (req, res) => {
  try {
    const { email, password, name } = req.body || {};
    
    if (!email || !password || !name) {
      return error(res, 400, 'İsim, email ve şifre zorunludur', 'validation_error');
    }
    
    if (String(password).length < 6) {
      return error(res, 400, 'Şifre en az 6 karakter olmalıdır', 'weak_password');
    }
    
    const normalized = String(email).toLowerCase().trim();
    const existing = await pool.query('SELECT id FROM users WHERE email = $1', [normalized]);
    
    if (existing.rowCount > 0) {
      return error(res, 400, 'Bu e-posta adresi zaten kullanımda', 'email_exists');
    }
    
    const hash = await bcrypt.hash(String(password), 10);
    
    // İşletme sahibinin business_name bilgisini de kopyalayabiliriz
    const ownerRes = await pool.query('SELECT business_name FROM users WHERE id = $1', [req.user.id]);
    const businessName = ownerRes.rows[0]?.business_name || '';

    const result = await pool.query(
      `INSERT INTO users (email, password_hash, name, role, business_name, is_active, employer_id, created_at)
       VALUES ($1, $2, $3, 'employee', $4, true, $5, now())
       RETURNING *`,
      [normalized, hash, name, businessName, req.user.id]
    );
    
    res.status(201).json(mapUser(result.rows[0]));
  } catch (e) {
    logger.error('employee create error:', e);
    return error(res, 500, 'Çalışan eklenirken hata oluştu');
  }
});

// Çalışan güncelle (isim, email veya durum)
router.put('/:id', requireAuth, requireOwner, async (req, res) => {
  try {
    const id = Number(req.params.id);
    const { name, email, isActive } = req.body || {};
    
    const existing = await pool.query(
      'SELECT * FROM users WHERE id = $1 AND employer_id = $2',
      [id, req.user.id]
    );
    
    if (existing.rowCount === 0) {
      return error(res, 404, 'Çalışan bulunamadı');
    }
    
    const cur = existing.rows[0];
    let newEmail = cur.email;
    
    if (email && email !== cur.email) {
      newEmail = String(email).toLowerCase().trim();
      const emailCheck = await pool.query(
        'SELECT id FROM users WHERE email = $1 AND id != $2',
        [newEmail, id]
      );
      if (emailCheck.rowCount > 0) {
        return error(res, 400, 'Bu e-posta adresi başka bir hesap tarafından kullanılıyor', 'email_exists');
      }
    }
    
    const result = await pool.query(
      `UPDATE users SET 
         name = $1, 
         email = $2, 
         is_active = $3
       WHERE id = $4 AND employer_id = $5
       RETURNING *`,
      [
        name !== undefined ? name : cur.name,
        newEmail,
        isActive !== undefined ? isActive : cur.is_active,
        id,
        req.user.id
      ]
    );
    
    res.json(mapUser(result.rows[0]));
  } catch (e) {
    logger.error('employee update error:', e);
    return error(res, 500, 'Çalışan güncellenirken hata oluştu');
  }
});

// Çalışan şifresini sıfırla (sadece owner yapabilir)
router.post('/:id/reset-password', requireAuth, requireOwner, async (req, res) => {
  try {
    const id = Number(req.params.id);
    const { newPassword } = req.body || {};
    
    if (!newPassword || String(newPassword).length < 6) {
      return error(res, 400, 'Şifre en az 6 karakter olmalıdır', 'weak_password');
    }
    
    const existing = await pool.query(
      'SELECT id FROM users WHERE id = $1 AND employer_id = $2',
      [id, req.user.id]
    );
    
    if (existing.rowCount === 0) {
      return error(res, 404, 'Çalışan bulunamadı');
    }
    
    const hash = await bcrypt.hash(String(newPassword), 10);
    
    await pool.query(
      'UPDATE users SET password_hash = $1 WHERE id = $2',
      [hash, id]
    );
    
    // Güvenlik için çalışanın oturumlarını kapat
    await pool.query('DELETE FROM refresh_tokens WHERE user_id = $1', [id]);
    
    res.json({ success: true, message: 'Şifre başarıyla güncellendi' });
  } catch (e) {
    logger.error('employee password reset error:', e);
    return error(res, 500, 'Şifre sıfırlanırken hata oluştu');
  }
});

// Çalışanı kalıcı olarak sil (soft delete yerine hard delete yapabiliriz veya sadece inaktif yapabiliriz)
router.delete('/:id', requireAuth, requireOwner, async (req, res) => {
  try {
    const id = Number(req.params.id);
    
    // Veri bütünlüğü için hard delete yerine inaktif yapıp erişimini kesmek daha iyi olabilir,
    // ancak isteniyorsa silinebilir. Burada hard delete yapıyoruz.
    const result = await pool.query(
      'DELETE FROM users WHERE id = $1 AND employer_id = $2 RETURNING id',
      [id, req.user.id]
    );
    
    if (result.rowCount === 0) {
      return error(res, 404, 'Çalışan bulunamadı');
    }
    
    res.json({ success: true });
  } catch (e) {
    logger.error('employee delete error:', e);
    return error(res, 500, 'Çalışan silinirken hata oluştu');
  }
});

module.exports = router;
