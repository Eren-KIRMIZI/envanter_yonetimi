// Integration: veresiye → stok düşer, satış kaydı oluşur; ödeme → kalan borç doğru.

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

async function newUser(prefix) {
  const u = await registerUser(server, prefix);
  assert.equal(u.status, 200);
  created.push(u.user.id);
  return u;
}

async function createProduct(token, name, stock) {
  const res = await request(server, 'POST', '/api/products', {
    token,
    body: { name, price: 10, purchasePrice: 4, stock, minStock: 2, category: 'Nalburiye' },
  });
  assert.equal(res.status, 201);
  return res.json;
}

async function productStock(token, id) {
  const res = await request(server, 'GET', '/api/products', { token });
  const p = res.json.find((x) => x.id === id);
  return p.stock;
}

test('veresiye oluşturmak stok düşürür ve credit satış kaydı ekler', async () => {
  const u = await newUser('Veresiye');
  const prod = await createProduct(u.token, 'Civata', 30);

  const credit = await request(server, 'POST', '/api/credits', {
    token: u.token,
    body: {
      customerName: 'Ahmet',
      customerSurname: 'Test',
      totalAmount: 50,
      dueDate: '2030-01-01T00:00:00.000Z',
      items: [{ productId: prod.id, productName: 'Civata', quantity: 5, unitPrice: 10 }],
    },
  });
  assert.equal(credit.status, 201);
  assert.equal(credit.json.remainingAmount, 50);
  assert.equal(credit.json.status, 'active');

  // Stok 30 - 5 = 25
  assert.equal(await productStock(u.token, prod.id), 25, 'veresiye stok düşürmeli');

  // Veresiye satış kaydı: sale_type=credit, credit_id bağlı
  const sales = await request(server, 'GET', '/api/sales', { token: u.token });
  const creditSale = sales.json.find((s) => s.creditId === credit.json.id);
  assert.ok(creditSale, 'veresiye satış kaydı oluşmalı');
  assert.equal(creditSale.saleType, 'credit');
  assert.equal(creditSale.productId, prod.id);
  assert.equal(creditSale.totalPrice, 50);
});

test('veresiye yetersiz stokta engellenir', async () => {
  const u = await newUser('KrediAz');
  const prod = await createProduct(u.token, 'Vida', 2);

  const credit = await request(server, 'POST', '/api/credits', {
    token: u.token,
    body: {
      customerName: 'Musteri',
      totalAmount: 50,
      items: [{ productId: prod.id, productName: 'Vida', quantity: 9, unitPrice: 10 }],
    },
  });
  assert.equal(credit.status, 400);
  assert.equal(credit.json.error.code, 'insufficient_stock');
  assert.equal(await productStock(u.token, prod.id), 2, 'hata stoku değiştirmemeli');
});

test('ödeme kalan borcu doğru hesaplar', async () => {
  const u = await newUser('Odeme');
  const credit = await request(server, 'POST', '/api/credits', {
    token: u.token,
    body: { customerName: 'Musteri', totalAmount: 100 },
  });
  assert.equal(credit.status, 201);
  assert.equal(credit.json.remainingAmount, 100);

  const pay1 = await request(server, 'POST', `/api/credits/${credit.json.id}/payments`, {
    token: u.token,
    body: { amount: 40, method: 'cash' },
  });
  assert.equal(pay1.status, 200);
  assert.equal(pay1.json.paidAmount, 40);
  assert.equal(pay1.json.remainingAmount, 60);
  assert.equal(pay1.json.status, 'active');

  const pay2 = await request(server, 'POST', `/api/credits/${credit.json.id}/payments`, {
    token: u.token,
    body: { amount: 60 },
  });
  assert.equal(pay2.json.paidAmount, 100);
  assert.equal(pay2.json.remainingAmount, 0);
  assert.equal(pay2.json.status, 'paid');
});

test('ödeme kayıtları payments dizisine eklenir', async () => {
  const u = await newUser('OdemeHrk');
  const credit = await request(server, 'POST', '/api/credits', {
    token: u.token,
    body: { customerName: 'Musteri', totalAmount: 50 },
  });
  await request(server, 'POST', `/api/credits/${credit.json.id}/payments`, {
    token: u.token,
    body: { amount: 20, method: 'card', notes: 'kartla' },
  });

  const list = await request(server, 'GET', '/api/credits', { token: u.token });
  const c = list.json.find((x) => x.id === credit.json.id);
  assert.equal(c.payments.length, 1);
  assert.equal(c.payments[0].amount, 20);
  assert.equal(c.payments[0].method, 'card');
  assert.equal(c.payments[0].notes, 'kartla');
});

test('tam ödeme sonrası durum paid olur, ek ödeme remainingAmount\'ı değiştirir', async () => {
  const u = await newUser('Fazla');
  const credit = await request(server, 'POST', '/api/credits', {
    token: u.token,
    body: { customerName: 'Musteri', totalAmount: 30 },
  });
  const pay = await request(server, 'POST', `/api/credits/${credit.json.id}/payments`, {
    token: u.token,
    body: { amount: 35 },
  });
  assert.equal(pay.json.remainingAmount, -5);
  assert.equal(pay.json.status, 'paid');
});
