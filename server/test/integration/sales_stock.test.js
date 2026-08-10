// Integration: satış → stok düşer, iade → stok geri gelir.
// Gerçek Express uygulamasini ephemeral portta baslatir, stokya_test DB'sini kullanir.

const test = require('node:test');
const assert = require('node:assert/strict');

const {
  init,
  startServer,
  request,
  registerUser,
  cleanupUser,
  closePool,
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

// Her testte taze bir isletme (admin) olustur.
async function newUser(prefix) {
  const u = await registerUser(server, prefix);
  assert.equal(u.status, 200, 'kayit basarili olmali');
  created.push(u.user.id);
  return u;
}

async function createProduct(token, body = {}) {
  const res = await request(server, 'POST', '/api/products', {
    token,
    body: {
      name: 'Civata',
      brand: 'Test',
      price: 5,
      purchasePrice: 2,
      stock: 50,
      minStock: 5,
      category: 'Nalburiye',
      ...body,
    },
  });
  assert.equal(res.status, 201, 'urun olusturulmali');
  return res.json;
}

async function productStock(token, id) {
  const res = await request(server, 'GET', '/api/products', { token });
  assert.equal(res.status, 200);
  const p = res.json.find((x) => x.id === id);
  assert.ok(p, 'urun listede olmali');
  return p.stock;
}

test('satış stok düşürür', async () => {
  const u = await newUser('Satis');
  const prod = await createProduct(u.token, { stock: 50 });

  const sale = await request(server, 'POST', '/api/sales', {
    token: u.token,
    body: { productId: prod.id, productName: prod.name, quantity: 10, unitPrice: 5 },
  });
  assert.equal(sale.status, 201);
  assert.equal(sale.json.totalPrice, 50);

  assert.equal(await productStock(u.token, prod.id), 40, 'satış sonrası 50-10=40');
});

test('satış stok hareketi kaydeder (sale, -qty)', async () => {
  const u = await newUser('Hareket');
  const prod = await createProduct(u.token, { stock: 30 });
  await request(server, 'POST', '/api/sales', {
    token: u.token,
    body: { productId: prod.id, productName: prod.name, quantity: 6, unitPrice: 5 },
  });

  const moves = await request(server, 'GET', `/api/products/${prod.id}/movements`, {
    token: u.token,
  });
  assert.equal(moves.status, 200);
  const saleMove = moves.json.find((m) => m.type === 'sale');
  assert.ok(saleMove, 'sale tipinde hareket olmali');
  assert.equal(saleMove.quantity, -6);
});

test('iade stoku geri yükler', async () => {
  const u = await newUser('Iade');
  const prod = await createProduct(u.token, { stock: 80 });
  const sale = await request(server, 'POST', '/api/sales', {
    token: u.token,
    body: { productId: prod.id, productName: prod.name, quantity: 10, unitPrice: 5 },
  });
  assert.equal(await productStock(u.token, prod.id), 70);

  const refund = await request(server, 'POST', `/api/sales/${sale.json.id}/refund`, {
    token: u.token,
    body: { reason: 'test iade' },
  });
  assert.equal(refund.status, 200);
  assert.equal(refund.json.status, 'refunded');

  assert.equal(await productStock(u.token, prod.id), 80, 'iade sonrası stok geri gelir');
});

test('iade hareketi refund tipinde kaydedilir', async () => {
  const u = await newUser('IadeHrk');
  const prod = await createProduct(u.token, { stock: 20 });
  const sale = await request(server, 'POST', '/api/sales', {
    token: u.token,
    body: { productId: prod.id, productName: prod.name, quantity: 5, unitPrice: 5 },
  });
  await request(server, 'POST', `/api/sales/${sale.json.id}/refund`, {
    token: u.token,
    body: { reason: 'iade' },
  });

  const moves = await request(server, 'GET', `/api/products/${prod.id}/movements`, {
    token: u.token,
  });
  assert.ok(moves.json.some((m) => m.type === 'refund' && m.quantity === 5));
});

test('iade edilen satış bir daha iade edilemez', async () => {
  const u = await newUser('CiftIade');
  const prod = await createProduct(u.token, { stock: 10 });
  const sale = await request(server, 'POST', '/api/sales', {
    token: u.token,
    body: { productId: prod.id, productName: prod.name, quantity: 2, unitPrice: 5 },
  });
  await request(server, 'POST', `/api/sales/${sale.json.id}/refund`, {
    token: u.token,
    body: { reason: 'x' },
  });

  const again = await request(server, 'POST', `/api/sales/${sale.json.id}/refund`, {
    token: u.token,
    body: {},
  });
  assert.equal(again.status, 400);
  assert.equal(again.json.error.code, 'already_refunded');
});

test('yetersiz stokta satış engellenir ve stok değişmez', async () => {
  const u = await newUser('AzStok');
  const prod = await createProduct(u.token, { stock: 3 });

  const sale = await request(server, 'POST', '/api/sales', {
    token: u.token,
    body: { productId: prod.id, productName: prod.name, quantity: 99, unitPrice: 5 },
  });
  assert.equal(sale.status, 400);
  assert.equal(sale.json.error.code, 'insufficient_stock');

  assert.equal(await productStock(u.token, prod.id), 3, 'başarısız satış stoku değiştirmez');
});

test('veresiye satışı iade edilemez', async () => {
  const u = await newUser('KrediIade');
  const prod = await createProduct(u.token, { stock: 20 });

  const credit = await request(server, 'POST', '/api/credits', {
    token: u.token,
    body: {
      customerName: 'Musteri',
      totalAmount: 25,
      items: [{ productId: prod.id, productName: prod.name, quantity: 5, unitPrice: 5 }],
    },
  });
  assert.equal(credit.status, 201);

  const list = await request(server, 'GET', '/api/sales', { token: u.token });
  const creditSale = list.json.find((s) => s.creditId === credit.json.id);
  assert.ok(creditSale, 'veresiye satış kaydı oluşmalı');

  const refund = await request(server, 'POST', `/api/sales/${creditSale.id}/refund`, {
    token: u.token,
    body: { reason: 'x' },
  });
  assert.equal(refund.status, 400);
  assert.equal(refund.json.error.code, 'credit_refund_not_allowed');
});
