const jwt = require('jsonwebtoken');
const { error } = require('../utils/errors');

// JWT secret çözümlemesi (saf; test edilebilir).
// - Production'da JWT_SECRET zorunlu ve en az 32 karakterdir.
// - Geliştirmede secret yoksa sabit geliştirme varsayılanı kullanılır.
function resolveJwtSecret(nodeEnv, secret) {
  if (secret) {
    if (nodeEnv === 'production' && String(secret).length < 32) {
      throw new Error(
        'JWT_SECRET cok kisa. Production icin en az 32 karakter kullanin.'
      );
    }
    return { secret: String(secret), devFallback: false };
  }
  if (nodeEnv === 'production') {
    throw new Error('JWT_SECRET ortam degiskeni zorunludur. Sunucu baslatilmiyor.');
  }
  console.warn(
    'UYARI: JWT_SECRET ortam degiskeni tanimli degil. ' +
      'Gelistirme varsayilani kullaniliyor; production icin mutlaka ayarlayin.'
  );
  return { secret: 'stokya-dev-secret', devFallback: true };
}

let resolved;
try {
  resolved = resolveJwtSecret(process.env.NODE_ENV, process.env.JWT_SECRET);
} catch (e) {
  console.error(e.message);
  if (process.env.NODE_ENV === 'production') process.exit(1);
  resolved = { secret: 'stokya-dev-secret', devFallback: true };
}
const secret = resolved.secret;

const crypto = require('crypto');

function signToken(user) {
  return jwt.sign(
    { 
      id: user.id, 
      email: user.email, 
      role: user.role,
      employerId: user.employer_id 
    },
    secret,
    { expiresIn: '15m', algorithm: 'HS256' }
  );
}

function generateRefreshToken() {
  return crypto.randomBytes(40).toString('hex');
}

function requireAuth(req, res, next) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) return error(res, 401, 'Yetkilendirme gerekli', 'auth_required');
  try {
    // algorithms: HS256 sabitlendi — alg confusion saldirilarini engeller.
    req.user = jwt.verify(token, secret, { algorithms: ['HS256'] });
    // İşlem yapılan asıl işletme id'sini (businessId) ayarla
    req.user.businessId = req.user.employerId || req.user.id;
    next();
  } catch (e) {
    return error(res, 401, 'Geçersiz token', 'invalid_token');
  }
}

// Sistem yoneticisi (role='system') erisim kontrolu.
// Normal isletme kullanicilari (role='admin'/'employee') /api/admin uclarina
// erisemez. Token role'u imzada tasinir; rol degisirse yeniden giris gerekir.
function requireSystemAdmin(req, res, next) {
  requireAuth(req, res, () => {
    if (req.user.role !== 'system') {
      return error(res, 403, 'Bu uca erişim yetkiniz yok', 'forbidden');
    }
    next();
  });
}

module.exports = { signToken, generateRefreshToken, requireAuth, requireSystemAdmin, resolveJwtSecret, JWT_SECRET: secret };
