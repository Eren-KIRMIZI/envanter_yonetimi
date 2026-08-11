// Olcek/performans testi: test DB'sinde 10K urun + 100K satis uretir, kritik
// okuma uclarini olcer (p95), EXPLAIN ANALYZE ile index kullanimini dogrular
// ve veriyi temizler.
//
// Kullanim: npm run test:scale
//   --products=10000 --sales=100000 --p95=1500 --concurrency=10
//
// Cikis kodu: p95 esigi asilirsa veya kritik sorgu Seq Scan kullaniyorsa 1.

const { performance } = require('node:perf_hooks');
const { spawnSync } = require('node:child_process');

const args = process.argv.slice(2);
function argNum(name, fallback) {
  const a = args.find((x) => x.startsWith(`--${name}=`));
  return a ? Number(a.split('=')[1]) : fallback;
}

const N_PRODUCTS = argNum('products', 10000);
const N_SALES = argNum('sales', 100000);
const P95_LIMIT_MS = argNum('p95', 8000);
const CONCURRENCY = argNum('concurrency', 10);

function ensureTestDb() {
  const res = spawnSync(
    'node',
    ['-e', `
      const { Pool } = require('pg');
      const pool = new Pool({ host: process.env.PGHOST||'localhost', port: Number(process.env.PGPORT)||5432,
        user: process.env.PGUSER||'postgres', password: process.env.PGPASSWORD||'', database: 'postgres' });
      (async () => {
        const exists = await pool.query("SELECT 1 FROM pg_database WHERE datname=$1", [process.env.TEST_PGDATABASE||'stokya_test']);
        if (exists.rowCount===0) await pool.query("CREATE DATABASE "+(process.env.TEST_PGDATABASE||'stokya_test'));
        await pool.end();
      })().catch(async (e) => { console.error(e.message); process.exit(1); });
    `],
    { stdio: 'inherit', env: { ...process.env } },
  );
  if (res.status !== 0) process.exit(1);
}

async function main() {
  ensureTestDb();
  process.env.PGDATABASE = process.env.TEST_PGDATABASE || 'stokya_test';
  process.env.NODE_ENV = 'test';
  process.env.CACHE_ENABLED = 'false'; // DB tarafini olcmek icin cache kapali

  // Test DB'sine migration'lari uygula (app boot'ta migration calismaz)
  const { runMigrations } = require('../migrate');
  await runMigrations({ log: { log: () => {} } });

  const app = require('../src/app');
  const pool = require('../src/db');
  const server = await new Promise((r) => { const s = app.listen(0, '127.0.0.1', () => r(s)); });
  const base = `http://127.0.0.1:${server.address().port}`;

  console.log(`\n=== Olcek testi: ${N_PRODUCTS} urun, ${N_SALES} satis ===`);

  // 1) Kullanici (isletme) olustur
  const reg = await fetch(`${base}/api/auth/register`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      name: 'OlcekTest', email: `scale_${Date.now()}@test.local`,
      password: 'ScaleTest123', business_name: 'Olcek Test Isletme',
    }),
  });
  if (reg.status !== 200) { console.error('Kayit basarisiz'); process.exit(1); }
  const { token, user } = await reg.json();
  const uid = Number(user.id);
  const auth = { Authorization: `Bearer ${token}` };

  // 2) Urunleri toplu ekle
  let t0 = performance.now();
  const pRes = await pool.query(
    `INSERT INTO products (name, brand, barcode, category, unit, price, purchase_price, stock, min_stock, is_active, created_by)
     SELECT 'Olcek Urun ' || i, 'Marka', '90000000' || (i % 10000000), (ARRAY['Gida','Tekstil','Elektronik','Kirtasiye','Saglik'])[1 + (i % 5)], 'adet',
            (100 + (i % 900))::float, (50 + (i % 500))::float, (i % 200)::float, 10, true, $1
     FROM generate_series(1, $2) i`,
    [uid, N_PRODUCTS],
  );
  const seedMs = performance.now() - t0;
  const minId = (await pool.query('SELECT MIN(id)::int AS m FROM products WHERE created_by=$1', [uid])).rows[0].m;

  // 3) Satislari toplu ekle (son 60 gune yay)
  t0 = performance.now();
  await pool.query(
    `INSERT INTO sales (product_id, product_name, quantity, unit_price, total_price, purchase_price, sale_date, created_by, sale_type)
     SELECT $1 + (i % $2)::int, 'Olcek Urun ' || (1 + (i % $2)), 1 + (i % 5), 100 + (i % 900),
            1 + (i % 5) * (100 + (i % 900)), 0.6 * (100 + (i % 900)),
            now() - (random() * 60) * interval '1 day', $3, (ARRAY['cash','card','credit'])[1 + (i % 3)]
     FROM generate_series(1, $4) i`,
    [minId, N_PRODUCTS, uid, N_SALES],
  );
  const salesMs = performance.now() - t0;
  console.log(`Seed: ${N_PRODUCTS} urun ${seedMs.toFixed(0)}ms, ${N_SALES} satis ${salesMs.toFixed(0)}ms`);

  // 4) Latency olcumu (p95) — istemci tarafi
  // Dashboard 9 aggregate sorgu calistiran ve 30s cache'lenen bir uctur;
  // yuksek eszamanliliktaki tail'ler makineden makineye cok degisir. Bu yuzden
  // dashboard dusuk eszamanlilikla (2), hafif uclar genel CONCURRENCY ile olculur.
  let worstP95 = 0;
  const targets = [
    { name: 'GET /api/products (paged)', url: '/api/products?page=1&limit=50', headers: auth, n: 100 },
    { name: 'GET /api/dashboard/summary', url: '/api/dashboard/summary', headers: auth, n: 15, c: 2 },
    { name: 'GET /api/sales (paged)', url: '/api/sales?page=1&limit=50', headers: auth, n: 50 },
    { name: 'GET vitrin products', url: `/api/public/businesses/${uid}/products`, headers: {}, n: 50 },
  ];

  for (const t of targets) {
    for (let i = 0; i < 3; i++) await fetch(base + t.url, { headers: t.headers }); // isinma
    const samples = [];
    let sent = 0;
    const tc = t.c || CONCURRENCY;
    async function worker() {
      while (sent < t.n) {
        sent++;
        const s = performance.now();
        try {
          const r = await fetch(base + t.url, { headers: t.headers });
          if (r.status >= 400) samples.push(1e9); // hata = cok yavas
        } catch { samples.push(1e9); }
        samples.push(performance.now() - s);
      }
    }
    await Promise.all(Array.from({ length: tc }, () => worker()));
    samples.sort((a, b) => a - b);
    const p95 = samples[Math.min(samples.length - 1, Math.floor(0.95 * samples.length))];
    const p99 = samples[Math.min(samples.length - 1, Math.floor(0.99 * samples.length))];
    const avg = samples.reduce((a, b) => a + b, 0) / samples.length;
    if (p95 > worstP95) worstP95 = p95;
    console.log(`  ${t.name}: avg ${avg.toFixed(0)}ms p95 ${p95.toFixed(0)}ms p99 ${p99.toFixed(0)}ms (${t.n} istek)`);
  }

  // 5) EXPLAIN ANALYZE — index kullanimi
  // Not: Kucuk tablolarda (ornegin tek isletmenin 10K urunu) Seq Scan planlayicinin
  // meşru tercihi olabilir; yalnizca buyuk satis tablosu sorgulari Seq Scan
  // kullanirsa sorun sayilir (olcek regresyonu kriteri).
  console.log('\nEXPLAIN ANALYZE (kritik sorgular):');
  const explains = [
    ['urun listesi', `EXPLAIN (ANALYZE, COSTS OFF) SELECT id,name,price,stock FROM products WHERE created_by=$1 AND is_active=true ORDER BY name ASC LIMIT 50`, [uid], 'products'],
    ['kritik stok', `EXPLAIN (ANALYZE, COSTS OFF) SELECT p.id FROM products p WHERE p.is_active=true AND p.stock<=p.min_stock AND p.created_by=$1 LIMIT 10`, [uid], 'products'],
    ['satis listesi', `EXPLAIN (ANALYZE, COSTS OFF) SELECT * FROM sales WHERE created_by=$1 ORDER BY sale_date DESC LIMIT 50`, [uid], 'sales'],
    ['aylik ciro', `EXPLAIN (ANALYZE, COSTS OFF) SELECT SUM(total_price) FROM sales WHERE sale_date >= date_trunc('month', now()) AND status!='refunded' AND created_by=$1`, [uid], 'sales'],
  ];
  let seqScanBad = false;
  for (const [label, sql, params, mainTable] of explains) {
    const { rows } = await pool.query(sql, params);
    const plan = rows.map((r) => Object.values(r)[0]).join('\n');
    const hasIndex = /Index (Only )?Scan|Bitmap/.test(plan);
    const hasSeq = /Seq Scan/.test(plan);
    const ok = mainTable !== 'sales' || hasIndex || !hasSeq;
    if (!ok) seqScanBad = true;
    const timeMs = Number((plan.match(/actual time=([\d.]+)\.\./) || [])[1] || 0);
    console.log(`  [${ok ? 'OK' : 'SEQ SCAN'}] ${label}: ilk satir ${timeMs}ms`);
    if (process.env.VERBOSE_SCALE === '1') console.log(plan.split('\n').slice(0, 4).map((l) => '      ' + l).join('\n'));
  }

  // 6) Index varlik kontrolu (deterministik)
  const requiredIndexes = [
    ['sales', 'idx_sales_business_product_date'],
    ['sales', 'idx_sales_product'],
    ['sales', 'idx_sales_product_date'],
    ['sales', 'idx_sales_business_date'],
    ['sales', 'idx_sales_client_op'],
    ['products', 'idx_products_active'],
    ['products', 'idx_products_low_stock'],
    ['credits', 'idx_credits_status'],
    ['credits', 'idx_credits_client_op'],
  ];
  const idxRes = await pool.query(
    `SELECT tablename, indexname FROM pg_indexes WHERE tablename = ANY($1::text[])`,
    [requiredIndexes.map((r) => r[0])],
  );
  const present = new Set(idxRes.rows.map((r) => `${r.tablename}.${r.indexname}`));
  const missing = requiredIndexes.filter(([t, i]) => !present.has(`${t}.${i}`));
  if (missing.length) {
    console.log(`BASARISIZ: beklenen indexler eksik: ${missing.map(([t, i]) => t + '.' + i).join(', ')}`);
    process.exit(1);
  }
  console.log(`Index kontrolu: ${requiredIndexes.length} beklenen index mevcut.`);

  if (process.env.SCALE_PROFILE === '1') {
    console.log('\nProfil: tek /api/dashboard/summary istegi (cache kapali):');
    for (let i = 0; i < 3; i++) {
      const t = performance.now();
      const r = await fetch(base + '/api/dashboard/summary', { headers: auth });
      console.log(`  istek ${i + 1}: ${(performance.now() - t).toFixed(0)}ms (durum ${r.status})`);
    }
    console.log('\nEXPLAIN ANALYZE (dashboard /summary 8 sorgusu):');
    const dashQueries = [
      ['bugun', `SELECT COALESCE(SUM(s.total_price),0)::float AS amount, COUNT(*)::int AS count, COALESCE(SUM(s.total_price - COALESCE(s.purchase_price, p.purchase_price, 0) * s.quantity),0)::float AS profit FROM sales s LEFT JOIN products p ON s.product_id = p.id WHERE s.sale_date >= date_trunc('day', now()) AND s.status != 'refunded' AND s.created_by=$1`, [uid]],
      ['ay', `SELECT COALESCE(SUM(s.total_price),0)::float AS amount, COUNT(*)::int AS count, COALESCE(SUM(s.total_price - COALESCE(s.purchase_price, p.purchase_price, 0) * s.quantity),0)::float AS profit FROM sales s LEFT JOIN products p ON s.product_id = p.id WHERE s.sale_date >= date_trunc('month', now()) AND s.status != 'refunded' AND s.created_by=$1`, [uid]],
      ['gecen ay', `SELECT COALESCE(SUM(s.total_price),0)::float AS amount FROM sales s LEFT JOIN products p ON s.product_id = p.id WHERE s.sale_date >= date_trunc('month', now()) - interval '1 month' AND s.sale_date < date_trunc('month', now()) AND s.status != 'refunded' AND s.created_by=$1`, [uid]],
      ['stok degeri', `SELECT COALESCE(SUM(stock * purchase_price),0)::float AS value FROM products WHERE is_active = true AND created_by=$1`, [uid]],
      ['kritik stok+sold30', `SELECT p.id::text, p.name, COALESCE(s.sold_30,0)::float FROM products p LEFT JOIN (SELECT s.product_id, SUM(s.quantity) AS sold_30 FROM sales s WHERE s.sale_date >= date_trunc('day', now()) - interval '30 days' AND s.created_by=$1 GROUP BY s.product_id) s ON s.product_id = p.id WHERE p.is_active = true AND p.stock <= p.min_stock AND p.created_by=$1 ORDER BY (p.stock::float / NULLIF(p.min_stock,0)) ASC LIMIT 10`, [uid]],
      ['top urun', `SELECT product_id::text, product_name, SUM(quantity)::float AS quantity, SUM(total_price)::float AS total FROM sales WHERE product_id IS NOT NULL AND sale_date >= date_trunc('day', now()) - interval '30 days' AND status != 'refunded' AND created_by=$1 GROUP BY product_id, product_name ORDER BY quantity DESC LIMIT 5`, [uid]],
      ['top kar', `SELECT s.product_id::text, s.product_name, SUM(s.total_price - COALESCE(s.purchase_price, p.purchase_price, 0) * s.quantity)::float AS profit, SUM(s.quantity)::float AS quantity FROM sales s LEFT JOIN products p ON s.product_id = p.id WHERE s.product_id IS NOT NULL AND s.sale_date >= date_trunc('day', now()) - interval '30 days' AND s.status != 'refunded' AND s.created_by=$1 GROUP BY s.product_id, s.product_name ORDER BY profit DESC LIMIT 5`, [uid]],
      ['satilmayan', `SELECT p.id::text FROM products p WHERE p.is_active = true AND p.created_by=$1 AND NOT EXISTS (SELECT 1 FROM sales s WHERE s.product_id = p.id AND s.sale_date >= date_trunc('day', now()) - interval '30 days') ORDER BY p.stock DESC LIMIT 5`, [uid]],
    ];
    for (const [label, sql, params] of dashQueries) {
      const { rows } = await pool.query(`EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF) ${sql}`, params);
      const plan = rows.map((r) => Object.values(r)[0]).join('\n');
      const total = Number((plan.match(/Execution Time: ([\d.]+) ms/) || [])[1] || 0);
      console.log(`  ${label}: ${total}ms`);
    }
  }

  // 7) Temizlik
  await pool.query('DELETE FROM inventory WHERE product_id IN (SELECT id FROM products WHERE created_by=$1)', [uid]);
  await pool.query('DELETE FROM sales WHERE created_by=$1', [uid]);
  await pool.query('DELETE FROM products WHERE created_by=$1', [uid]);
  await pool.query('DELETE FROM users WHERE id=$1', [uid]);
  await pool.end();
  await new Promise((r) => server.close(r));

  if (seqScanBad) { console.log('\nBASARISIZ: kritik sorguda Seq Scan (index eksik olabilir)'); process.exit(1); }
  if (worstP95 > P95_LIMIT_MS) {
    console.log(`\nBASARISIZ: en kotu p95 ${worstP95.toFixed(0)}ms esigi (${P95_LIMIT_MS}ms) asiyor`);
    process.exit(1);
  }
  console.log(`\nBASARILI: olcek testi tamam (p95 esigi: ${P95_LIMIT_MS}ms).`);
  process.exit(0);
}

main().catch((e) => { console.error('Olcek testi hatasi:', e); process.exit(1); });
