// Integration: rate limiting — gerçek 429 davranışı.
//
// DİKKAT: bu test, src/app require edilmeden ÖNCE env ile limitleri düşürür.
// helper/integration kendi sürecinde app'i require ettiği için bu dosyanın
// ortamı yalnızca bu dosyayı etkiler (her test dosyası ayrı proses).

process.env.AUTH_RATE_LIMIT_MAX = '2';
process.env.AUTH_RATE_LIMIT_WINDOW_MS = '60000';
process.env.PUBLIC_RATE_LIMIT_MAX = '3';
process.env.PUBLIC_RATE_LIMIT_WINDOW_MS = '60000';

const test = require('node:test');
const assert = require('node:assert/strict');

const { init, startServer, request, closePool } = require('../helpers/integration');

let server;

test.before(async () => {
  await init();
  server = await startServer();
});

test.after(async () => {
  server.close();
  await closePool();
});

test('auth: belirlenen deneme limiti asilinca 429 too_many_attempts', async () => {
  const body = { email: 'rate@test.local', password: 'YanlisSifre123' };

  const first = await request(server, 'POST', '/api/auth/login', { body });
  const second = await request(server, 'POST', '/api/auth/login', { body });
  const third = await request(server, 'POST', '/api/auth/login', { body });

  assert.equal(first.status, 401, 'ilk deneme normal karsiliksiz kalir');
  assert.equal(second.status, 401, 'ikinci deneme normal karsiliksiz kalir');
  assert.equal(third.status, 429, 'ucuncu deneme engellenir');
  assert.equal(third.json.error.code, 'too_many_attempts');
});

test('public: vitrin ucu kacaklasmaya karsi sinirli', async () => {
  const a = await request(server, 'GET', '/api/public/products');
  const b = await request(server, 'GET', '/api/public/products');
  const c = await request(server, 'GET', '/api/public/products');
  const d = await request(server, 'GET', '/api/public/products');

  assert.equal(a.status, 200);
  assert.equal(b.status, 200);
  assert.equal(c.status, 200);
  assert.equal(d.status, 429);
  assert.equal(d.json.error.code, 'rate_limited');
});
