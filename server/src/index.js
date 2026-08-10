require('dotenv').config();
const express = require('express');
const cors = require('cors');
const path = require('path');

const authRoutes = require('./routes/auth');
const productRoutes = require('./routes/products');
const saleRoutes = require('./routes/sales');
const creditRoutes = require('./routes/credits');
const noteRoutes = require('./routes/notes');
const appointmentRoutes = require('./routes/appointments');
const publicRoutes = require('./routes/public');
const uploadRoutes = require('./routes/upload');
const favoriteRoutes = require('./routes/favorites');
const dashboardRoutes = require('./routes/dashboard');
const { runMigrations } = require('../migrate');

const app = express();
const PORT = Number(process.env.PORT) || 3000;

app.use(cors());
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));

// Yuklenen goruntuleri statik servis et
app.use('/uploads', express.static(path.join(__dirname, '..', 'uploads')));

app.use('/api/auth', authRoutes);
app.use('/api/products', productRoutes);
app.use('/api/sales', saleRoutes);
app.use('/api/credits', creditRoutes);
app.use('/api/notes', noteRoutes);
app.use('/api/appointments', appointmentRoutes);
app.use('/api/public', publicRoutes);
app.use('/api/upload', uploadRoutes);
app.use('/api/favorites', favoriteRoutes);
app.use('/api/dashboard', dashboardRoutes);

app.get('/api/health', (req, res) => {
  res.json({ status: 'ok' });
});

app.use((req, res) => {
  res.status(404).json({ error: 'Böyle bir uç bulunamadı' });
});

// Hata yakalayici
app.use((err, req, res, next) => {
  console.error('Unhandled error:', err);
  res.status(500).json({ error: err.message || 'Beklenmeyen bir hata oluştu' });
});

// Migration'lari sunucu baslamadan once uygula (SKIP_MIGRATIONS=true ile atlanabilir).
async function start() {
  if (process.env.SKIP_MIGRATIONS !== 'true') {
    try {
      await runMigrations();
    } catch (e) {
      console.error('Migration hatasi, sunucu baslatilamadi:', e.message);
      process.exit(1);
    }
  }
  app.listen(PORT, () => {
    console.log(`Stokya API ${PORT} portunda çalışıyor`);
    console.log(`PostgreSQL bağlantısı: ${process.env.PGHOST || 'localhost'}:${process.env.PGPORT || 5432}/${process.env.PGDATABASE || 'stokya'}`);
  });
}

start();
