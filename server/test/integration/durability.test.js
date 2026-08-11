// Integration: dayaniklilik — veritabani kapanisinda davranis.
// - pool baglanti hatasi sunucuyu cokermez (ayakta kalir)
// - DB down iken istekler 500 yerine 503 (service_unavailable) doner
// - DB geri gelince ayni pool ile istekler basariya doner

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

test('durability: DB down istegi 503 doner, sonrasinda pool kurtarilir', async () => {
  const u = await register('DuraBiz');
  const ok = await request(server, 'GET', '/api/products', { token: u.token });
  assert.equal(ok.status, 200, 'onkosul: saglikli istek calismali');

  // pool.query'yi baglanti hatasi uretecek sekilde gecersiz kil (simule DB down).
  // Once pool 'error' eventi yayinlanir (pg-pool dusen baglantiyi boyle haber
  // eder); bu, db.js'nin "DB down" isaretini tetikler.
  pool.emit('error', new Error('Connection terminated unexpectedly'));
  const origQuery = pool.query.bind(pool);
  pool.query = async () => {
    const err = new Error('Connection terminated unexpectedly');
    err.code = 'ECONNREFUSED';
    throw err;
  };

  try {
    const res = await request(server, 'GET', '/api/products', { token: u.token });
    assert.equal(res.status, 503, 'DB down iken 503 donmeli');
    assert.equal(res.json.error.code, 'service_unavailable');
  } finally {
    pool.query = origQuery; // simülasyonu kaldir
  }

  const after = await request(server, 'GET', '/api/products', { token: u.token });
  assert.equal(after.status, 200, 'pool kurtarilinca istek tekrar basarili olmali');
});

test('durability: pool error eventi sureci cokermez', async () => {
  const u = await register('DuraEvt');

  // Eger handler eksikse bu emit uncaughtException ile test prosesini oldurur.
  pool.emit('error', new Error('Connection terminated unexpectedly'));

  // Sunucu hala ayakta ve saglikli yanit verebiliyor olmali.
  const res = await request(server, 'GET', '/api/auth/me', { token: u.token });
  assert.equal(res.status, 200);
  assert.equal(res.json.user.email.toLowerCase(), u.email.toLowerCase());
});

test('durability: DB down iken saglik ucuna ulasilabilir', async () => {
  const origQuery = pool.query.bind(pool);
  pool.query = async () => {
    const err = new Error('connect ECONNREFUSED 127.0.0.1:5432');
    err.code = 'ECONNREFUSED';
    throw err;
  };

  try {
    const res = await request(server, 'GET', '/api/health');
    assert.equal(res.status, 200, '/api/health DB bagimlisi olmamali');
  } finally {
    pool.query = origQuery;
  }
});
