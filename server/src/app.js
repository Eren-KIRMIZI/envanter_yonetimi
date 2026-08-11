// Express uygulaması (test'lerin ephemeral portta başlatabilmesi için ayrı modül).
// index.js bu uygulamayı alıp dinlemeye başlar; integration test'leri
// app.listen(0) ile rastgele bir portta başlatabilir.

require('dotenv').config();
const express = require('express');
const cors = require('cors');
const path = require('path');

const authRoutes = require('./routes/auth');
const productRoutes = require('./routes/products');
const saleRoutes = require('./routes/sales');
const creditRoutes = require('./routes/credits');
const employeeRoutes = require('./routes/employees');
const noteRoutes = require('./routes/notes');
const appointmentRoutes = require('./routes/appointments');
const publicRoutes = require('./routes/public');
const uploadRoutes = require('./routes/upload');
const favoriteRoutes = require('./routes/favorites');
const dashboardRoutes = require('./routes/dashboard');
const adminRoutes = require('./routes/admin');
const streamRoutes = require('./routes/stream');
const { requestLogger } = require('./monitoring');
const { notFound, errorHandler } = require('./utils/errors');
const {
  corsOptions,
  rateLimitConfig,
  makeLimiter,
  securityHeaders,
} = require('./security');
const swaggerUi = require('swagger-ui-express');
const swaggerSpecs = require('./swagger');

const app = express();
const PORT = Number(process.env.PORT) || 3000;
app.set('port', PORT);

// Proxy arkasında çalışırken TRUST_PROXY=true; aksi halde rate limit gerçek
// istemci IP'sini kullanamaz. Varsayılan kapalıdır (IP spoofing'i önler).
app.set('trust proxy', process.env.TRUST_PROXY === 'true');

app.use(securityHeaders());
app.use(cors(corsOptions()));
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));
app.use(requestLogger);

// Rate limiting (env'den yapılandırılır; testler RATE_LIMIT_DISABLED kullanabilir)
const rl = rateLimitConfig();
if (!rl.disabled) {
  app.use(
    '/api',
    makeLimiter({ windowMs: rl.global.windowMs, max: rl.global.max })
  );
  app.use(
    '/api/auth',
    makeLimiter({
      windowMs: rl.auth.windowMs,
      max: rl.auth.max,
      code: 'too_many_attempts',
      message:
        'Çok fazla deneme yapıldı. Hesabınızı korumak için lütfen biraz sonra tekrar deneyin.',
    })
  );
  app.use(
    '/api/public',
    makeLimiter({
      windowMs: rl.public.windowMs,
      max: rl.public.max,
      code: 'rate_limited',
    })
  );
}

// Yuklenen goruntuleri statik servis et (helmet nosniff başlığını da uygular)
app.use('/uploads', express.static(path.join(__dirname, '..', 'uploads')));

app.use('/api/auth', authRoutes);
app.use('/api/products', productRoutes);
app.use('/api/sales', saleRoutes);
app.use('/api/credits', creditRoutes);
app.use('/api/employees', employeeRoutes);
app.use('/api/notes', noteRoutes);
app.use('/api/appointments', appointmentRoutes);
app.use('/api/public', publicRoutes);
app.use('/api/upload', uploadRoutes);
app.use('/api/favorites', favoriteRoutes);
app.use('/api/dashboard', dashboardRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/stream', streamRoutes);

app.get('/api/health', (req, res) => {
  res.json({ status: 'ok' });
});

// API Dokümantasyonu (geliştirme/demo ortamında açık, prod'da env ile kapatılabilir)
if (process.env.ENABLE_DOCS !== 'false') {
  app.use('/api/docs', swaggerUi.serve, swaggerUi.setup(swaggerSpecs, {
    customSiteTitle: 'Stokya API Docs',
    swaggerOptions: { persistAuthorization: true },
  }));
}

app.use(notFound);

// Merkezi hata yakalayici (standardize { error: { code, message } })
app.use(errorHandler);

module.exports = app;
