// Security: SQL injection saldirilarina karsi regresyon.
// Tum sorgular parametreli oldugu icin saldirilarin 200+veri sizdirma yapmamasi,
// hata mesajlarinin SQL diyalekti sizdirmamasi ve veritabaninin bozulmamasi dogrulanir.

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

const SQL_DIALECT = /syntax|operator does not exist|relation .* does not exist|column .* does not exist|pg_|SQLState|DROP TABLE|UNION/i;

test('SQLi saldirilari veri sizdirmaz ve veritabanini bozmaz', async () => {
  const a = await registerUser(server, 'InjA');
  created.push(a.user.id);

  // Test dosyalari ayni DB'yi paralel kullandigi icin mutlak sayi degil,
  // goreli tutarlilik kontrol edilir.
  const attackProductName = `'; DROP TABLE products;--`;
  const attackNoteTitle = `'); DELETE FROM notes;--`;
  const attackSaleName = `'; DELETE FROM sales;--`;

  const attacks = [
    { method: 'POST', path: '/api/auth/login', body: { email: `' OR '1'='1`, password: 'x' } },
    { method: 'POST', path: '/api/auth/login', body: { email: `admin'--`, password: 'x' } },
    {
      method: 'POST',
      path: '/api/auth/login',
      body: { email: `x' UNION SELECT id,email,password_hash FROM users--`, password: 'x' },
    },
    { method: 'POST', path: '/api/auth/login', body: { email: a.email, password: `' OR '1'='1` } },
    {
      method: 'POST',
      path: '/api/products',
      token: a.token,
      body: { name: attackProductName, price: 5 },
    },
    {
      method: 'POST',
      path: '/api/notes',
      token: a.token,
      body: { title: attackNoteTitle },
    },
    {
      method: 'POST',
      path: '/api/sales',
      token: a.token,
      body: { productName: attackSaleName, quantity: 1, unitPrice: 1 },
    },
    { method: 'GET', path: "/api/public/businesses/1 OR 1=1" },
    { method: 'GET', path: "/api/public/businesses/1; DROP TABLE users;--" },
    { method: 'GET', path: "/api/public/businesses/' OR '1'='1" },
    { method: 'GET', path: "/api/products?limit=1;DROP TABLE users", token: a.token },
    { method: 'GET', path: "/api/products?page=' OR '1'='1", token: a.token },
    { method: 'GET', path: '/api/sales?limit=999999999999999999999', token: a.token },
  ];

  for (const atk of attacks) {
    const res = await request(server, atk.method, atk.path, {
      token: atk.token,
      body: atk.body,
    });
    const text = JSON.stringify(res.json);
    if (res.status >= 400) {
      // Hata yanitlari SQL diyalekti sizdirmamali (200'de saldiri metni
      // kaydedilen veri olarak yansir, bu normaldir).
      assert.ok(
        !SQL_DIALECT.test(text),
        `saldiri SQL diyalekti sizdirdi: ${atk.method} ${atk.path} -> ${text}`
      );
    }
    assert.ok(
      !text.includes('password_hash'),
      `saldiri hash sizdirdi: ${atk.method} ${atk.path}`
    );
    assert.ok(
      res.status !== 200 || !text.includes(a.email),
      `saldiri baska veriye eristi: ${atk.method} ${atk.path}`
    );
  }

  // Veritabani saglam: saldiri metinleri yalnizca veri olarak kaydedildi;
  // hicbir tablo bozulmadi ve kullanici hala var.
  const attackProduct = await pool.query(
    'SELECT COUNT(*)::int AS n FROM products WHERE name=$1',
    [attackProductName]
  );
  assert.equal(attackProduct.rows[0].n, 1, 'saldiri metni urun adi olarak saklandi (inert)');

  const attackNote = await pool.query(
    'SELECT COUNT(*)::int AS n FROM notes WHERE title=$1',
    [attackNoteTitle]
  );
  assert.equal(attackNote.rows[0].n, 1, 'saldiri metni not basligi olarak saklandi (inert)');

  const attackSale = await pool.query(
    'SELECT COUNT(*)::int AS n FROM sales WHERE product_name=$1',
    [attackSaleName]
  );
  assert.equal(attackSale.rows[0].n, 1, 'saldiri metni satis adi olarak saklandi (inert)');

  const userStillThere = await pool.query('SELECT COUNT(*)::int AS n FROM users WHERE email=$1', [
    a.email.toLowerCase(),
  ]);
  assert.equal(userStillThere.rows[0].n, 1, 'kullanici kaydi duruyor');

  // Normal islemler hala calisiyor.
  const login = await request(server, 'POST', '/api/auth/login', {
    body: { email: a.email, password: 'TestSifre123' },
  });
  assert.equal(login.status, 200);
  const list = await request(server, 'GET', '/api/products', { token: login.json.token });
  assert.equal(list.status, 200);
});
