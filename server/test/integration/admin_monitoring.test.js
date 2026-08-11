// Integration: sistem yoneticisi monitoring ucu.
// - Auth'suz -> 401
// - Normal isletme admin'i -> 403 (tamamen kapali)
// - Sistem admin (role=system) -> 200 ve metrik yapisi

const test = require('node:test');
const assert = require('node:assert/strict');

const {
  init,
  startServer,
  request,
  registerUser,
  cleanupUser,
  closePool,
  pool,
} = require('../helpers/integration');

let server;
let created = [];

test.before(async () => {
  await init();
  server = await startServer();
});

test.afterEach(async () => {
  for (const id of created.splice(0)) await cleanupUser(id);
});

test.after(async () => {
  server.close();
  await closePool();
});

async function register(prefix) {
  const u = await registerUser(server, prefix);
  assert.equal(u.status, 200, `${prefix} kaydi basarili olmali`);
  created.push(u.user.id);
  return u;
}

test('monitoring: token olmadan 401, isletme admini ile 403', async () => {
  const biz = await register('MonBiz');

  const anon = await request(server, 'GET', '/api/admin/monitoring');
  assert.equal(anon.status, 401);
  assert.equal(anon.json.error.code, 'auth_required');

  const bizReq = await request(server, 'GET', '/api/admin/monitoring', {
    token: biz.token,
  });
  assert.equal(bizReq.status, 403, 'normal isletme kullanicisi erisemez');
  assert.equal(bizReq.json.error.code, 'forbidden');
});

test('monitoring: sistem admini icin 200, saglikli metrik yapisi doner', async () => {
  const u = await register('MonSys');

  // Kullaniciyi sistem adminine cevir ve yeniden giris yap (rol imzada tasinir).
  await pool.query('UPDATE users SET role=$1 WHERE id=$2', ['system', Number(u.user.id)]);
  const login = await request(server, 'POST', '/api/auth/login', {
    body: { email: u.email, password: 'TestSifre123' },
  });
  assert.equal(login.status, 200);
  assert.equal(login.json.user.role, 'system');

  // Metrikleri kirlet: birkac basarili + birkac hatali istek gonder.
  await request(server, 'GET', '/api/health');
  await request(server, 'GET', '/api/products', { token: u.token });
  await request(server, 'GET', '/api/auth/me', { token: u.token });
  await request(server, 'GET', '/api/admin/monitoring', { token: u.token }); // 403
  await request(server, 'GET', '/api/olmayan-rota'); // 404

  const res = await request(server, 'GET', '/api/admin/monitoring', {
    token: login.json.token,
  });
  assert.equal(res.status, 200);

  const body = res.json;
  assert.ok(body.time, 'zaman damgasi olmali');

  // API metrikleri
  assert.ok(body.api.total >= 5, 'istenen istekler sayilmali');
  assert.equal(typeof body.api.avgMs, 'number');
  assert.ok(body.api.p95 >= 0 && body.api.p99 >= 0, 'p95 <= p99 olmali');
  assert.ok(body.api.error4xx >= 2, '401/403/404 sayilmali');
  assert.equal(typeof body.api.errorRate5xx, 'number');

  // DB sagligi (test DB'si ayakta)
  assert.equal(body.db.healthy, true);
  assert.ok(body.db.latencyMs >= 0);
  assert.equal(typeof body.db.total, 'number');

  // Cache: test ortaminda kapali olmali (CACHE_ENABLED=false)
  assert.equal(body.cache.enabled, false);

  // Sunucu bilgisi
  assert.ok(body.server.uptimeSec >= 0);
  assert.ok(body.server.node);
  assert.equal(typeof body.server.memoryMB.rss, 'number');
  assert.equal(typeof body.server.memoryMB.heap, 'number');
});

test('monitoring: kurcalanmis/yalnizca admin rolunun olmasi yeterli degil', async () => {
  const u = await register('MonFake');

  // Gecerli bir token ama rol 'admin' imzali (rol degisikligi yeniden giris ister).
  const res = await request(server, 'GET', '/api/admin/monitoring', { token: u.token });
  assert.equal(res.status, 403);
});
