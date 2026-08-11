// Sistem yoneticisi (role='system') olusturma.
//
// SYSTEM_ADMIN_EMAIL + SYSTEM_ADMIN_PASSWORD env degiskenleri verilirse
// sunucu acilisinda sistem yoneticisi kullanicisi olusturulur/guncellenir.
// Bu kullanici normal isletme kullanicilarinin goremedigi /api/admin uclarina
// erisir. Env verilmezse no-op (sistem admin yoktur).

const bcrypt = require('bcryptjs');
const pool = require('./db');

async function ensureSystemAdmin() {
  const email = process.env.SYSTEM_ADMIN_EMAIL;
  const password = process.env.SYSTEM_ADMIN_PASSWORD;
  if (!email || !password) return null;

  const normalized = String(email).toLowerCase().trim();
  if (!normalized.includes('@')) {
    throw new Error('SYSTEM_ADMIN_EMAIL gecersiz');
  }
  if (String(password).length < 8) {
    throw new Error('SYSTEM_ADMIN_PASSWORD en az 8 karakter olmalidir');
  }

  const hash = await bcrypt.hash(String(password), 10);
  const result = await pool.query(
    `INSERT INTO users (email, password_hash, name, role, business_name, is_active, created_at, last_login_at)
     VALUES ($1, $2, 'Sistem Yoneticisi', 'system', 'Stokya', true, now(), now())
     ON CONFLICT (email) DO UPDATE
       SET password_hash = EXCLUDED.password_hash, role = 'system', is_active = true
     RETURNING id`,
    [normalized, hash]
  );
  return result.rows[0].id;
}

module.exports = { ensureSystemAdmin };
