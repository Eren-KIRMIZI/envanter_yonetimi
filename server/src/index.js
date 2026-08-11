require('dotenv').config();
const app = require('./app');
const { runMigrations } = require('../migrate');
const { ensureSystemAdmin } = require('./systemAdmin');
const logger = require('./utils/logger');

const PORT = app.get('port');

function validateEnv() {
  const requiredVars = ['JWT_SECRET', 'PGPASSWORD', 'PGUSER', 'PGDATABASE'];
  const missing = requiredVars.filter(v => !process.env[v]);
  if (missing.length > 0) {
    logger.error(`Eksik çevresel değişkenler: ${missing.join(', ')}`);
    process.exit(1);
  }
}

// Migration'lari sunucu baslamadan once uygula (SKIP_MIGRATIONS=true ile atlanabilir).
async function start() {
  validateEnv();
  
  if (process.env.SKIP_MIGRATIONS !== 'true') {
    try {
      await runMigrations();
    } catch (e) {
      logger.error(`Migration hatasi, sunucu baslatilamadi: ${e.message}`);
      process.exit(1);
    }
  }
  try {
    const sys = await ensureSystemAdmin();
    if (sys) console.log('Sistem yoneticisi hazir');
  } catch (e) {
    logger.error(`Sistem yoneticisi olusturulamadi: ${e.message}`);
    process.exit(1);
  }
  app.listen(PORT, () => {
    console.log(`Stokya API ${PORT} portunda çalışıyor`);
    console.log(`PostgreSQL bağlantısı: ${process.env.PGHOST || 'localhost'}:${process.env.PGPORT || 5432}/${process.env.PGDATABASE || 'stokya'}`);
  });
}

start();
