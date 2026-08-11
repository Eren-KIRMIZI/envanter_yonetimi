const { Pool } = require('pg');
const logger = require('./utils/logger');

const pool = new Pool({
  host: process.env.PGHOST || 'localhost',
  port: Number(process.env.PGPORT) || 5432,
  user: process.env.PGUSER || 'postgres',
  password: process.env.PGPASSWORD || '',
  database: process.env.PGDATABASE || 'stokya',
  max: Number(process.env.PG_POOL_MAX) || 20,
});

// Baglanti hatasi sinyali. Kayitli 'error' handler yoksa Node, pool'un idle
// client hatalarinda uncaughtException ile sureci oldurur; bu handler DB
// kapanisinda sunucunun ayakta kalmasini saglar (dayaniklilik).
// Hangi hatalarin "DB down" sayilacagini belirleyen yardimci:
function isConnectionError(err) {
  if (!err) return false;
  const code = String(err.code || '');
  if (['ECONNREFUSED', 'ENOTFOUND', 'ETIMEDOUT', 'ECONNRESET', 'EAI_AGAIN'].includes(code)) return true;
  if (code.startsWith('08')) return true; // SQLSTATE connection_exception
  if (code === '57P03' || code === '57P02') return true; // cannot_connect_now / crash_shutdown
  const msg = String(err.message || '');
  return /connection terminated|connection refused|timeout expired|getaddrinfo|no such host|server does not support|Client has encountered a connection error/i.test(msg);
}

let lastDbDownAt = 0;
pool.on('error', (err) => {
  lastDbDownAt = Date.now();
  logger.error('PostgreSQL baglanti hatasi (sunucu ayakta kaliyor):', err.message || err);
});

// query/connect cagrilarini sarmalayip baglanti hatalarini isaretler.
// Boylece route'lar 500 dondurse bile merkezi error() helper'i 503 dondurur.
// Not: pg-pool ic cagrilari callback stili kullandigindan yalnizca promise
// donen cagrilar sarmalanir (thenable olmayan geri donusler aynen iletilir).
for (const method of ['query', 'connect']) {
  const original = pool[method].bind(pool);
  pool[method] = function wrapped(...args) {
    const ret = original(...args);
    if (ret && typeof ret.catch === 'function') {
      return ret.catch((err) => {
        if (isConnectionError(err)) lastDbDownAt = Date.now();
        throw err;
      });
    }
    return ret;
  };
}

pool.isDbDown = () => Date.now() - lastDbDownAt < 30000;

module.exports = pool;
