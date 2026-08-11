// Security: kimlik dogrulama akislari ve token kullanimi.
// - Kayit dogrulamalari (email/sifre/duplicate)
// - Login: kullanici numaralandirmasi yok (var/yok ayrimi sizdirilmaz)
// - Token: eksik, bozuk, kurcalanmis, suresi dolmus -> 401

const test = require('node:test');
const assert = require('node:assert/strict');
const jwt = require('jsonwebtoken');

const {
  init,
  startServer,
  request,
  registerUser,
  cleanupUser,
  closePool,
} = require('../helpers/integration');

const { JWT_SECRET } = require('../../src/middleware/auth');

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

test('register: email ve sifre zorunludur (validation_error)', async () => {
  const noEmail = await request(server, 'POST', '/api/auth/register', {
    body: { password: 'TestSifre123' },
  });
  assert.equal(noEmail.status, 400);
  assert.equal(noEmail.json.error.code, 'validation_error');

  const noPass = await request(server, 'POST', '/api/auth/register', {
    body: { email: 'yenisi@test.local' },
  });
  assert.equal(noPass.status, 400);
  assert.equal(noPass.json.error.code, 'validation_error');
});

test('register: zayif sifre reddedilir (weak_password)', async () => {
  const res = await request(server, 'POST', '/api/auth/register', {
    body: { email: 'zayif@test.local', password: '12345' },
  });
  assert.equal(res.status, 400);
  assert.equal(res.json.error.code, 'weak_password');
});

test('register: ayni email tekrar kullanilamaz (email_exists)', async () => {
  const u = await registerUser(server, 'Dup');
  created.push(u.user.id);

  const dup = await request(server, 'POST', '/api/auth/register', {
    body: { email: u.email, password: 'TestSifre123' },
  });
  assert.equal(dup.status, 400);
  assert.equal(dup.json.error.code, 'email_exists');
});

test('login: yanlis sifre ile kayitli email ayni genel hata ile reddedilir', async () => {
  const u = await registerUser(server, 'Lg');
  created.push(u.user.id);

  const res = await request(server, 'POST', '/api/auth/login', {
    body: { email: u.email, password: 'YanlisSifre' },
  });
  assert.equal(res.status, 401);
  assert.equal(res.json.error.code, 'invalid_credentials');
  assert.equal(res.json.error.message, 'Geçersiz email veya şifre.');
});

test('login: kayitli olmayan email kayitli email ile ayni hata verir (enumeration yok)', async () => {
  const res = await request(server, 'POST', '/api/auth/login', {
    body: { email: 'varolmayan@test.local', password: 'TestSifre123' },
  });
  assert.equal(res.status, 401);
  assert.equal(res.json.error.code, 'invalid_credentials');
  assert.equal(
    res.json.error.message,
    'Geçersiz email veya şifre.',
    'mesaj var/yok ayrimi yapmamali'
  );
});

test('login: token ve kullanici bilgisi doner, role admin olur', async () => {
  const u = await registerUser(server, 'Ok');
  created.push(u.user.id);

  const res = await request(server, 'POST', '/api/auth/login', {
    body: { email: u.email, password: 'TestSifre123' },
  });
  assert.equal(res.status, 200);
  assert.ok(res.json.token);
  assert.equal(res.json.user.email, u.email.toLowerCase(), 'email küçük harfe normalize edilir');
  assert.equal(res.json.user.role, 'admin');
});

test('me: token olmadan 401 auth_required', async () => {
  const res = await request(server, 'GET', '/api/auth/me');
  assert.equal(res.status, 401);
  assert.equal(res.json.error.code, 'auth_required');
});

test('me: bozuk token 401 invalid_token', async () => {
  const res = await request(server, 'GET', '/api/auth/me', {
    token: 'garbage.token.deger',
  });
  assert.equal(res.status, 401);
  assert.equal(res.json.error.code, 'invalid_token');
});

test('me: kurcalanmis (imza bozuk) token 401 invalid_token', async () => {
  const u = await registerUser(server, 'Tamper');
  created.push(u.user.id);

  const good = jwt.sign({ id: Number(u.user.id), email: u.email, role: 'admin' }, JWT_SECRET, {
    algorithm: 'HS256',
  });
  const [header, payload, sig] = good.split('.');
  const tampered = `${header}.${payload}.${sig.slice(0, -2)}xx`;
  const res = await request(server, 'GET', '/api/auth/me', { token: tampered });
  assert.equal(res.status, 401);
  assert.equal(res.json.error.code, 'invalid_token');
});

test('me: suresi dolmus token 401 invalid_token', async () => {
  const u = await registerUser(server, 'Exp');
  created.push(u.user.id);

  const expired = jwt.sign(
    { id: Number(u.user.id), email: u.email, role: 'admin' },
    JWT_SECRET,
    { algorithm: 'HS256', expiresIn: -60 }
  );
  const res = await request(server, 'GET', '/api/auth/me', { token: expired });
  assert.equal(res.status, 401);
});

test('change-password: yanlis mevcut sifre 401 invalid_current_password', async () => {
  const u = await registerUser(server, 'Cp');
  created.push(u.user.id);

  const res = await request(server, 'POST', '/api/auth/change-password', {
    token: u.token,
    body: { currentPassword: 'Yanlis', newPassword: 'YeniSifre123' },
  });
  assert.equal(res.status, 401);
  assert.equal(res.json.error.code, 'invalid_current_password');
});

test('change-email: mevcut sifre dogrulanmadan degismez', async () => {
  const u = await registerUser(server, 'Ce');
  created.push(u.user.id);

  const res = await request(server, 'POST', '/api/auth/change-email', {
    token: u.token,
    body: { newEmail: 'calinti@test.local', password: 'Yanlis' },
  });
  assert.equal(res.status, 401);
});
