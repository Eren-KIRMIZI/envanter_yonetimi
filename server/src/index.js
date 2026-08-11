require('dotenv').config();
const app = require('./app');
const { runMigrations } = require('../migrate');
const { ensureSystemAdmin } = require('./systemAdmin');

const PORT = app.get('port');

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
  try {
    const sys = await ensureSystemAdmin();
    if (sys) console.log('Sistem yoneticisi hazir');
  } catch (e) {
    console.error('Sistem yoneticisi olusturulamadi:', e.message);
    process.exit(1);
  }
  app.listen(PORT, () => {
    console.log(`Stokya API ${PORT} portunda çalışıyor`);
    console.log(`PostgreSQL bağlantısı: ${process.env.PGHOST || 'localhost'}:${process.env.PGPORT || 5432}/${process.env.PGDATABASE || 'stokya'}`);
  });
}

start();
