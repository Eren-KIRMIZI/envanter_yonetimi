// Integration test ortami.
//
// - Ayri bir test veritabani kullanir (varsayilan: stokya_test, TEST_PGDATABASE ile
//   degistirilebilir) ve kendisi hazirlar: veritabani yoksa olusturur, migration'lari
//   uygular.
// - Uygulamayi (`src/app`) rastgele bir portta (0) baslatip HTTP uzerinden test eder;
//   disaridan calisan bir sunucuya ihtiyac duymaz.
// - Redis/memurai testlerde kullanilmaz (CACHE_ENABLED=false), boylece testler
//   deterministiktir ve cache'e bagimli degildir.
//
// Dikkat: bu modul, `src/db` ve `src/app`'i require etmeden ONCE process.env'i
// ayarlamalidir. Node test runner her test dosyasini ayri bir surecte calistirdigi
// icin her dosyanin kendi sürecinde temiz ortam kurulur.

process.env.NODE_ENV = 'test';
require('dotenv').config();

const TEST_DB = process.env.TEST_PGDATABASE || 'stokya_test';

// Cache'i kapat (testler Redis'e bagimli olmasin)
process.env.CACHE_ENABLED = 'false';

// -- Test veritabani yoksa olustur -----------------------------------------
async function ensureTestDb() {
  const { Client } = require('pg');
  const admin = new Client({
    host: process.env.PGHOST || 'localhost',
    port: Number(process.env.PGPORT) || 5432,
    user: process.env.PGUSER || 'postgres',
    password: process.env.PGPASSWORD || '',
    database: 'postgres',
  });
  await admin.connect();
  try {
    const res = await admin.query(
      'SELECT 1 FROM pg_database WHERE datname = $1',
      [TEST_DB]
    );
    if (res.rowCount === 0) {
      // TEST_DB tek kaynak (env veya sabitimiz); identifier injection riski yok
      await admin.query(`CREATE DATABASE ${TEST_DB}`);
    }
  } finally {
    await admin.end();
  }
}

// -- Bu noktadan sonra src/db ve src/app test DB'sini kullanir -------------
process.env.PGDATABASE = TEST_DB;

const pool = require('../../src/db');
const app = require('../../src/app');
const { runMigrations } = require('../../migrate');

// Idempotent hazirlik: her test dosyasi (kendi surecinde) cagirir.
async function init() {
  await ensureTestDb();
  await runMigrations({ log: { log: () => {} } });
}

// Uygulamayi rastgele portta baslatir.
function startServer() {
  return new Promise((resolve) => {
    const server = app.listen(0, '127.0.0.1', () => resolve(server));
  });
}

function baseUrl(server) {
  return `http://127.0.0.1:${server.address().port}`;
}

async function request(server, method, urlPath, { token, body } = {}) {
  const headers = {};
  let payload;
  if (body !== undefined) {
    headers['Content-Type'] = 'application/json';
    payload = JSON.stringify(body);
  }
  if (token) headers.Authorization = `Bearer ${token}`;
  const res = await fetch(`${baseUrl(server)}${urlPath}`, {
    method,
    headers,
    body: payload,
  });
  const text = await res.text();
  let json = null;
  try {
    json = text ? JSON.parse(text) : null;
  } catch {
    json = null;
  }
  return { status: res.status, json, headers: res.headers };
}

// Benzersiz email ile yeni bir isletme (admin) olusturur.
async function registerUser(server, prefix, overrides = {}) {
  const stamp = `${Date.now()}_${Math.floor(Math.random() * 1e6)}`;
  const email = `${prefix}_${stamp}@test.local`;
  const res = await request(server, 'POST', '/api/auth/register', {
    body: {
      email,
      password: 'TestSifre123',
      name: prefix,
      businessName: `${prefix} Market`,
      ...overrides,
    },
  });
  return { email, status: res.status, token: res.json?.token, user: res.json?.user };
}

// Bir isletmenin test verilerini temizler (FK sirasina dikkat).
async function cleanupUser(userId) {
  if (!userId) return;
  const uid = Number(userId);
  await pool.query('DELETE FROM favorites WHERE user_id=$1', [uid]);
  await pool.query(
    'DELETE FROM inventory WHERE product_id IN (SELECT id FROM products WHERE created_by=$1)',
    [uid]
  );
  await pool.query('DELETE FROM sales WHERE created_by=$1', [uid]);
  await pool.query('DELETE FROM credits WHERE created_by=$1', [uid]);
  await pool.query('DELETE FROM notes WHERE created_by=$1', [uid]);
  await pool.query('DELETE FROM appointments WHERE business_id=$1', [uid]);
  await pool.query('DELETE FROM products WHERE created_by=$1', [uid]);
  await pool.query('DELETE FROM users WHERE id=$1', [uid]);
}

async function closePool() {
  await pool.end();
}

module.exports = {
  TEST_DB,
  pool,
  init,
  startServer,
  request,
  registerUser,
  cleanupUser,
  closePool,
};
