// Load/perf smoke testi: uygulamayi test DB'sinde ephemeral portta acar,
// okuma agirlikli istekleri belirli bir es-zamanlilikla atar ve istemci +
// sunucu tarafi (MetricsStore) latency/hata oranlarini raporlar.
//
// Kullanim:
//   npm run test:load                      (varsayilanlar)
//   npm run test:load -- --total=1000 --concurrency=30 --p95=600
//
// Ortam degiskenleri (varsayilan degerler):
//   TEST_PGDATABASE  test veritabani adi (varsayilan: stokya_test)
//   CACHE_ENABLED    false verilirse cache kapali yuk testi calistirilir
//
// Cikis kodu: p95 veya hata orani esigi asilirsa 1.

const { performance } = require('node:perf_hooks');
const { spawnSync } = require('node:child_process');

const args = process.argv.slice(2);
function argNum(name, fallback) {
  const a = args.find((x) => x.startsWith(`--${name}=`));
  return a ? Number(a.split('=')[1]) : fallback;
}

const TOTAL = argNum('total', 500);
const CONCURRENCY = argNum('concurrency', 20);
const P95_LIMIT_MS = argNum('p95', 800);
const ERROR_PCT_LIMIT = argNum('errorPct', 1);

// Calistirmadan once test DB'si hazir oldugundan emin ol (helper'daki gibi).
function ensureTestDb() {
  const db = process.env.TEST_PGDATABASE || 'stokya_test';
  const res = spawnSync(
    'node',
    ['-e', `
      const { Pool } = require('pg');
      const pool = new Pool({
        host: process.env.PGHOST || 'localhost',
        port: Number(process.env.PGPORT) || 5432,
        user: process.env.PGUSER || 'postgres',
        password: process.env.PGPASSWORD || '',
        database: 'postgres',
      });
      (async () => {
        const exists = await pool.query(
          "SELECT 1 FROM pg_database WHERE datname = $1", [process.env.TEST_PGDATABASE || 'stokya_test']
        );
        if (exists.rowCount === 0) {
          await pool.query("CREATE DATABASE " + (process.env.TEST_PGDATABASE || 'stokya_test'));
        }
        await pool.end();
      })().catch(async (e) => { console.error(e.message); process.exit(1); });
    `],
    { stdio: 'inherit', env: { ...process.env } },
  );
  if (res.status !== 0) {
    console.error('Test veritabani hazirlanamadi. Postgres ayakta mi?');
    process.exit(1);
  }
}

async function runLoad() {
  ensureTestDb();

  process.env.PGDATABASE = process.env.TEST_PGDATABASE || 'stokya_test';
  process.env.NODE_ENV = 'test'; // requestLogger sessiz + hata detayi yok
  if (process.env.CACHE_ENABLED === undefined) process.env.CACHE_ENABLED = 'true';

  const app = require('../src/app');
  const { metrics } = require('../src/monitoring');
  const cache = require('../src/cache');
  const pool = require('../src/db');

  const server = await new Promise((resolve) => {
    const s = app.listen(0, '127.0.0.1', () => resolve(s));
  });
  const port = server.address().port;
  const base = `http://127.0.0.1:${port}`;

  const registerRes = await fetch(`${base}/api/auth/register`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      name: 'LoadTest',
      email: `loadtest_${Date.now()}@test.local`,
      password: 'LoadTest123',
      business_name: 'LoadTest Isletme',
    }),
  });
  if (registerRes.status !== 200) {
    console.error(`Kayit basarisiz: ${registerRes.status}`);
    process.exit(1);
  }
  const { token, user } = await registerRes.json();
  const createdUserId = user.id;

  const auth = { Authorization: `Bearer ${token}` };

  // Hepsi istemci tarafindan olculecek istekler: okuma agirlikli hot path.
  const targets = [
    { name: 'GET /api/products', url: '/api/products', headers: auth },
    { name: 'GET /api/dashboard/summary', url: '/api/dashboard/summary', headers: auth },
    { name: 'GET /api/health', url: '/api/health' },
  ];

  // Isinma: cache bosken ilk istekler dogal olarak yavas olabilir.
  for (const t of targets) {
    await fetch(base + t.url, { headers: t.headers });
  }

  const start = performance.now();
  let sent = 0;
  let done = 0;
  let err4xx = 0;
  let err5xx = 0;
  const samples = [];

  async function worker() {
    while (sent < TOTAL) {
      const target = targets[sent % targets.length];
      sent++;
      const t0 = performance.now();
      try {
        const res = await fetch(base + target.url, { headers: target.headers });
        samples.push(performance.now() - t0);
        if (res.status >= 500) err5xx++;
        else if (res.status >= 400) err4xx++;
      } catch {
        samples.push(performance.now() - t0);
        err5xx++;
      }
      done++;
    }
  }

  const workers = Array.from({ length: CONCURRENCY }, () => worker());
  await Promise.all(workers);
  const elapsedMs = performance.now() - start;

  // Sunucu tarafi metrikleri (monitoring middleware'i de sayar)
  const snap = metrics.snapshot();

  // DB/cache sagligi (monitoring ucuyla ayni veriler, dogrudan)
  let dbHealthy = false;
  try {
    const t0 = performance.now();
    await pool.query('SELECT 1');
    const dbLatency = performance.now() - t0;
    dbHealthy = true;
    console.log(`  db ping: ${dbLatency.toFixed(1)} ms`);
  } catch {}
  const cacheEnabled = cache.isReady();

  samples.sort((a, b) => a - b);
  const pct = (p) => samples[Math.min(samples.length - 1, Math.floor(p * samples.length))] || 0;

  const rps = TOTAL / (elapsedMs / 1000);
  const errTotal = err4xx + err5xx;
  const errPct = (errTotal / TOTAL) * 100;

  console.log('\n=== Yuk testi sonuclari ===');
  console.log(`Istek  : ${TOTAL} (${targets.map((t) => t.name).join(', ')})`);
  console.log(`Es-zamanlilik: ${CONCURRENCY}`);
  console.log(`Sure   : ${(elapsedMs / 1000).toFixed(2)}s | RPS: ${rps.toFixed(1)}`);
  console.log('');
  console.log('Istemci tarafi:');
  console.log(`  avg : ${(samples.reduce((a, b) => a + b, 0) / samples.length).toFixed(1)} ms`);
  console.log(`  p95 : ${pct(0.95).toFixed(1)} ms | p99: ${pct(0.99).toFixed(1)} ms`);
  console.log(`  hata: ${errTotal} (${errPct.toFixed(2)}%) [4xx: ${err4xx}, 5xx: ${err5xx}]`);
  console.log('');
  console.log('Sunucu tarafi (MetricsStore, tum istekler):');
  console.log(`  total: ${snap.total} | avg: ${snap.avgMs.toFixed(1)} ms`);
  console.log(`  p95  : ${snap.p95.toFixed(1)} ms | p99: ${snap.p99.toFixed(1)} ms`);
  console.log(`  errorRate4xx: ${snap.errorRate4xx.toFixed(2)}% | errorRate5xx: ${snap.errorRate5xx.toFixed(2)}%`);
  console.log(`  db: ${dbHealthy ? 'healthy' : 'DEGIL'}`);
  console.log(`  cache: ${cacheEnabled ? 'enabled' : 'disabled'}`);

  // Test kullanicisini temizle (test DB'sini kirletme)
  try {
    await pool.query('DELETE FROM users WHERE id = $1', [Number(createdUserId)]);
  } catch {}
  await pool.end();
  await new Promise((resolve) => server.close(resolve));

  const failed =
    pct(0.95) > P95_LIMIT_MS ||
    errPct > ERROR_PCT_LIMIT ||
    snap.errorRate5xx > 0 ||
    !dbHealthy;
  if (failed) {
    console.log(
      `\nBASARISIZ: p95 > ${P95_LIMIT_MS}ms veya hata orani > %${ERROR_PCT_LIMIT} (veya 5xx var)`,
    );
    process.exit(1);
  }
  console.log('\nBASARILI: esiklerin altinda.');
  process.exit(0);
}

runLoad().catch((e) => {
  console.error('Yuk testi hatasi:', e);
  process.exit(1);
});
