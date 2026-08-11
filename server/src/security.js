// Güvenlik yapılandırması: rate limiting, CORS, güvenlik başlıkları.
//
// Tüm seçenekler ortam değişkenlerinden okunur; testler kendi süreçlerinde
// (src/app require edilmeden önce) env ayarlayarak davranışı sınayabilir.

const rateLimit = require('express-rate-limit');
const helmet = require('helmet');

// CORS origin kararı (saf; test edilebilir).
// - CORS_ORIGINS virgülle ayrılmış allowlist: sadece o origin'ler yansıtılır.
// - Production'da CORS_ORIGINS yoksa cross-origin tamamen kapatılır (uygulama
//   ile API aynı host'ta servis edilir; token tabanlı auth, çerez yoktur).
// - Geliştirme/test: tüm origin'lere izin verilir (flutter run rastgele port).
function corsOriginResolver(nodeEnv, originsEnv) {
  if (originsEnv && String(originsEnv).trim()) {
    const list = String(originsEnv)
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean);
    if (list.length) return list;
  }
  if (nodeEnv === 'production') return false;
  return true;
}

function corsOptions(env = process.env) {
  return {
    origin: corsOriginResolver(env.NODE_ENV, env.CORS_ORIGINS),
  };
}

// Rate limit ayarları (saf; testler düşük limitlerle gerçek 429 sınar).
function rateLimitConfig(env = process.env) {
  return {
    disabled: env.RATE_LIMIT_DISABLED === 'true',
    global: {
      windowMs: Number(env.GLOBAL_RATE_LIMIT_WINDOW_MS) || 15 * 60 * 1000,
      max: Number(env.GLOBAL_RATE_LIMIT_MAX) || 1000,
    },
    auth: {
      windowMs: Number(env.AUTH_RATE_LIMIT_WINDOW_MS) || 15 * 60 * 1000,
      max: Number(env.AUTH_RATE_LIMIT_MAX) || 20,
    },
    public: {
      windowMs: Number(env.PUBLIC_RATE_LIMIT_WINDOW_MS) || 60 * 1000,
      max: Number(env.PUBLIC_RATE_LIMIT_MAX) || 300,
    },
  };
}

// express-rate-limit kurulumu; yanıt her zaman { error: { code, message } }
// formatında, tutarlı.
function makeLimiter({ windowMs, max, message, code }) {
  return rateLimit({
    windowMs,
    max,
    standardHeaders: true,
    legacyHeaders: false,
    handler: (req, res) => {
      res.status(429).json({
        error: {
          code: code || 'rate_limited',
          message:
            message ||
            'Çok fazla istek gönderildi. Lütfen biraz sonra tekrar deneyin.',
        },
      });
    },
  });
}

// Güvenlik başlıkları. CSP kapalıdır çünkü API yanıtlarına aittir; Flutter
// web sayfası ayrı servis edilir. HSTS yalnızca production'da gönderilir.
function securityHeaders(env = process.env) {
  return helmet({
    contentSecurityPolicy: false,
    crossOriginEmbedderPolicy: false,
    strictTransportSecurity:
      env.NODE_ENV === 'production'
        ? { maxAge: 15552000, includeSubDomains: true }
        : false,
  });
}

module.exports = {
  corsOriginResolver,
  corsOptions,
  rateLimitConfig,
  makeLimiter,
  securityHeaders,
};
