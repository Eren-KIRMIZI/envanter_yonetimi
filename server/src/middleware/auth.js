const jwt = require('jsonwebtoken');
const { error } = require('../utils/errors');

// Production'da JWT_SECRET zorunludur; aksi halde token'lar forge edilebilir.
const JWT_SECRET = process.env.JWT_SECRET;
if (!JWT_SECRET) {
  if (process.env.NODE_ENV === 'production') {
    console.error('JWT_SECRET ortam değişkeni zorunludur. Sunucu başlatılmıyor.');
    process.exit(1);
  }
  console.warn(
    'UYARI: JWT_SECRET ortam değişkeni tanımlı değil. ' +
      'Geliştirme varsayılanı kullanılıyor; production için mutlaka ayarlayın.'
  );
}
const secret = JWT_SECRET || 'stokya-dev-secret';

function signToken(user) {
  return jwt.sign(
    { id: user.id, email: user.email, role: user.role },
    secret,
    { expiresIn: '30d' }
  );
}

function requireAuth(req, res, next) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) return error(res, 401, 'Yetkilendirme gerekli', 'auth_required');
  try {
    req.user = jwt.verify(token, secret);
    next();
  } catch (e) {
    return error(res, 401, 'Geçersiz token', 'invalid_token');
  }
}

module.exports = { signToken, requireAuth, JWT_SECRET: secret };
