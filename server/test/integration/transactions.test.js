// Integration: transaction atomikliği, doğrulama ve idempotency.
//
// Satış/veresiye akışlarında bir adım hata verirse hiçbir adımın kalıcı
// olmaması (tam rollback) ve aynı işlemin tekrar gönderilmesinin çift etki
// yaratmaması (idempotency) doğrulanır.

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

async function newUser(prefix) {
  const u = await registerUser(server, prefix);
  assert.equal(u.status, 200, 'kayit basarili olmali');
  created.push(u.user.id);
  return u;
}

async function createProduct(token, body = {}) {
  const res = await request(server, 'POST', '/api/products', {
    token,
    body: { name: 'Civata', price: 5, stock: 50, minStock: 5, ...body },
  });
  assert.equal(res.status, 201, 'urun olusturulmali');
  return res.json;
}

async function productStock(token, id) {
  const res = await request(server, 'GET', '/api/products', { token });
  const p = res.json.find((x) => x.id === id);
  assert.ok(p, 'urun listede olmali');
  return p.stock;
}

async function salesCount(token) {
  const res = await request(server, 'GET', '/api/sales', { token });
  return res.json.length;
}

// ---------------------------------------------------------------------------
// Atomiklik — tüm adımlar ya da hiçbiri
// ---------------------------------------------------------------------------

test('satış: geç aşamada hata (geçersiz creditId) stok dahil her şeyi geri alır', async () => {
  const u = await newUser('AtomSat');
  const prod = await createProduct(u.token, { stock: 10 });

  // Satış akışında stok düşer, satır kilitlenir; sonra credit sahiplik
  // kontrolü patlar → transaction ROLLBACK.
  const sale = await request(server, 'POST', '/api/sales', {
    token: u.token,
    body: {
      productId: prod.id,
      productName: prod.name,
      quantity: 4,
      unitPrice: 5,
      creditId: 999999,
    },
  });
  assert.equal(sale.status, 404);
  assert.equal(sale.json.error.code, 'credit_not_found');

  assert.equal(await productStock(u.token, prod.id), 10, 'stok düşmemeli');
  assert.equal(await salesCount(u.token), 0, 'satış kaydı olmamalı');
});

test('satış: yetersiz stokta stok ve satış kaydı hiç oluşmaz', async () => {
  const u = await newUser('AtomStk');
  const prod = await createProduct(u.token, { stock: 3 });

  const sale = await request(server, 'POST', '/api/sales', {
    token: u.token,
    body: { productId: prod.id, productName: prod.name, quantity: 99, unitPrice: 5 },
  });
  assert.equal(sale.status, 400);
  assert.equal(sale.json.error.code, 'insufficient_stock');
  assert.equal(await productStock(u.token, prod.id), 3);
  assert.equal(await salesCount(u.token), 0);
});

test('veresiye: ikinci kalem yetersiz stokta tüm akış geri alınır', async () => {
  const u = await newUser('AtomKrd');
  const a = await createProduct(u.token, { name: 'Urun A', stock: 10 });
  const b = await createProduct(u.token, { name: 'Urun B', stock: 2 });

  const credit = await request(server, 'POST', '/api/credits', {
    token: u.token,
    body: {
      customerName: 'Musteri',
      totalAmount: 500,
      items: [
        { productId: a.id, productName: 'Urun A', quantity: 5, unitPrice: 10 },
        { productId: b.id, productName: 'Urun B', quantity: 99, unitPrice: 10 },
      ],
    },
  });
  assert.equal(credit.status, 400);
  assert.equal(credit.json.error.code, 'insufficient_stock');

  // İlk kalemin stoku da geri alınmış olmalı (tam rollback)
  assert.equal(await productStock(u.token, a.id), 10, 'A stoku değişmemeli');
  assert.equal(await productStock(u.token, b.id), 2, 'B stoku değişmemeli');

  const credits = await request(server, 'GET', '/api/credits', { token: u.token });
  assert.equal(credits.json.length, 0, 'veresiye kaydı olmamalı');
  assert.equal(await salesCount(u.token), 0, 'satış kaydı olmamalı');
});

test('satış: eşzamanlı satışlarda toplam stok asla negatif olmaz, yalnızca biri kazanır', async () => {
  const u = await newUser('Yaris');
  const prod = await createProduct(u.token, { stock: 50 });

  const body = { productId: prod.id, productName: prod.name, quantity: 30, unitPrice: 5 };
  const [r1, r2] = await Promise.all([
    request(server, 'POST', '/api/sales', { token: u.token, body }),
    request(server, 'POST', '/api/sales', { token: u.token, body }),
  ]);

  const statuses = [r1.status, r2.status].sort();
  assert.deepEqual(statuses, [201, 400], 'biri başarılı, diğeri yetersiz stok');
  assert.equal(await productStock(u.token, prod.id), 20, '50 - 30 = 20, hiç negatif yok');
  assert.equal(await salesCount(u.token), 1);
});

test('iade: ürün soft-delete edilmiş olsa bile stok atomik geri yüklenir', async () => {
  const u = await newUser('IadeSil');
  const prod = await createProduct(u.token, { stock: 10 });
  const sale = await request(server, 'POST', '/api/sales', {
    token: u.token,
    body: { productId: prod.id, productName: prod.name, quantity: 4, unitPrice: 5 },
  });
  assert.equal(await productStock(u.token, prod.id), 6);

  await request(server, 'DELETE', `/api/products/${prod.id}`, { token: u.token });

  const refund = await request(server, 'POST', `/api/sales/${sale.json.id}/refund`, {
    token: u.token,
    body: { reason: 'iade' },
  });
  assert.equal(refund.status, 200);
  assert.equal(refund.json.status, 'refunded');

  const list = await request(server, 'GET', '/api/products', { token: u.token });
  assert.equal(list.json.length, 0, 'ürün listede yok (soft-delete)');

  // Soft-delete edilmiş ürünün stok satırı iade ile geri yüklendi mi?
  const row = await pool.query('SELECT stock FROM products WHERE id=$1', [prod.id]);
  assert.equal(Number(row.rows[0].stock), 10, 'iade sonrası stok 10 olmalı');

  // Hareket kaydı da oluştu mu?
  const moves = await pool.query(
    'SELECT movements FROM inventory WHERE product_id=$1',
    [prod.id]
  );
  assert.ok(
    (moves.rows[0].movements || []).some((m) => m.type === 'refund' && m.quantity === 4),
    'refund hareketi kayıtlı olmalı'
  );
});

// ---------------------------------------------------------------------------
// Doğrulama — kötü girdiler reddedilir, veri değişmez
// ---------------------------------------------------------------------------

test('satış doğrulama: sıfır/negatif miktar ve negatif fiyat reddedilir', async () => {
  const u = await newUser('Dogrula');
  const prod = await createProduct(u.token, { stock: 10 });

  for (const body of [
    { productId: prod.id, productName: 'x', quantity: 0, unitPrice: 5 },
    { productId: prod.id, productName: 'x', quantity: -5, unitPrice: 5 },
    { productId: prod.id, productName: 'x', quantity: 5, unitPrice: -1 },
    { productId: 'abc', productName: 'x', quantity: 5, unitPrice: 5 },
  ]) {
    const r = await request(server, 'POST', '/api/sales', { token: u.token, body });
    assert.equal(r.status, 400, `girdi reddedilmeli: ${JSON.stringify(body)}`);
    assert.equal(r.json.error.code, 'validation_error');
  }

  assert.equal(await productStock(u.token, prod.id), 10, 'stok hiç değişmemeli');
  assert.equal(await salesCount(u.token), 0);
});

test('veresiye doğrulama: negatif tutar reddedilir', async () => {
  const u = await newUser('DogrulaKrd');
  const r = await request(server, 'POST', '/api/credits', {
    token: u.token,
    body: { customerName: 'Musteri', totalAmount: -50 },
  });
  assert.equal(r.status, 400);
  assert.equal(r.json.error.code, 'validation_error');
});

test('ödeme doğrulama: sıfır ve negatif tutar reddedilir, veresiye değişmez', async () => {
  const u = await newUser('DogrulaOde');
  const credit = await request(server, 'POST', '/api/credits', {
    token: u.token,
    body: { customerName: 'Musteri', totalAmount: 100 },
  });
  assert.equal(credit.status, 201);

  for (const amount of [0, -20, 'abc']) {
    const r = await request(server, 'POST', `/api/credits/${credit.json.id}/payments`, {
      token: u.token,
      body: { amount },
    });
    assert.equal(r.status, 400, `gecersiz odeme reddedilmeli: ${amount}`);
    assert.equal(r.json.error.code, 'validation_error');
  }

  const list = await request(server, 'GET', '/api/credits', { token: u.token });
  const c = list.json.find((x) => x.id === credit.json.id);
  assert.equal(c.paidAmount, 0, 'ödeme eklenmemeli');
  assert.equal((c.payments || []).length, 0);
});

// ---------------------------------------------------------------------------
// Idempotency — aynı işlem iki kez gönderilirse tek etki
// ---------------------------------------------------------------------------

test('satış: aynı clientOpId ile tekrar eden istek tek satış ve tek stok düşümü yaratır', async () => {
  const u = await newUser('IdemSat');
  const prod = await createProduct(u.token, { stock: 10 });

  const body = {
    productId: prod.id,
    productName: prod.name,
    quantity: 3,
    unitPrice: 5,
    clientOpId: 'sale-op-123',
  };
  const first = await request(server, 'POST', '/api/sales', { token: u.token, body });
  assert.equal(first.status, 201);

  const second = await request(server, 'POST', '/api/sales', { token: u.token, body });
  assert.equal(second.status, 200);
  assert.equal(second.headers.get('idempotent-replay'), 'true');
  assert.equal(second.json.id, first.json.id, 'aynı kayıt döner');

  assert.equal(await productStock(u.token, prod.id), 7, 'stok yalnızca bir kez düşer');
  assert.equal(await salesCount(u.token), 1);
});

test('satış: eşzamanlı aynı clientOpId istekleri tek satış yaratır', async () => {
  const u = await newUser('IdemYaris');
  const prod = await createProduct(u.token, { stock: 10 });

  const body = {
    productId: prod.id,
    productName: prod.name,
    quantity: 3,
    unitPrice: 5,
    clientOpId: 'sale-op-race',
  };
  const [r1, r2] = await Promise.all([
    request(server, 'POST', '/api/sales', { token: u.token, body }),
    request(server, 'POST', '/api/sales', { token: u.token, body }),
  ]);

  const ok = [r1, r2].filter((r) => r.status === 201 || r.status === 200);
  assert.equal(ok.length, 2, 'her iki istek de yanıt alır');
  const ids = new Set(ok.map((r) => r.json.id));
  assert.equal(ids.size, 1, 'iki istek de aynı satışı görür');

  assert.equal(await productStock(u.token, prod.id), 7, 'stok tek kez düşer');
  assert.equal(await salesCount(u.token), 1);
});

test('veresiye: aynı clientOpId tekrarı tek kayıt ve tek stok düşümü yaratır', async () => {
  const u = await newUser('IdemKrd');
  const prod = await createProduct(u.token, { stock: 10 });

  const body = {
    customerName: 'Musteri',
    totalAmount: 50,
    clientOpId: 'credit-op-1',
    items: [{ productId: prod.id, productName: prod.name, quantity: 5, unitPrice: 10 }],
  };
  const first = await request(server, 'POST', '/api/credits', { token: u.token, body });
  assert.equal(first.status, 201);

  const second = await request(server, 'POST', '/api/credits', { token: u.token, body });
  assert.equal(second.status, 200);
  assert.equal(second.headers.get('idempotent-replay'), 'true');
  assert.equal(second.json.id, first.json.id);

  assert.equal(await productStock(u.token, prod.id), 5, 'stok tek kez düşer');
  assert.equal(await salesCount(u.token), 1, 'tek satış kaydı');
});

test('ödeme: aynı clientOpId tekrarı ikinci ödeme yaratmaz', async () => {
  const u = await newUser('IdemOde');
  const credit = await request(server, 'POST', '/api/credits', {
    token: u.token,
    body: { customerName: 'Musteri', totalAmount: 100 },
  });
  assert.equal(credit.status, 201);

  const pay = { amount: 30, clientOpId: 'pay-op-1' };
  const first = await request(server, 'POST', `/api/credits/${credit.json.id}/payments`, {
    token: u.token,
    body: pay,
  });
  assert.equal(first.status, 200);
  assert.equal(first.json.paidAmount, 30);

  const second = await request(server, 'POST', `/api/credits/${credit.json.id}/payments`, {
    token: u.token,
    body: pay,
  });
  assert.equal(second.status, 200);
  assert.equal(second.headers.get('idempotent-replay'), 'true');
  assert.equal(second.json.paidAmount, 30, 'ikinci kez ödeme eklenmez');

  const list = await request(server, 'GET', '/api/credits', { token: u.token });
  const c = list.json.find((x) => x.id === credit.json.id);
  assert.equal((c.payments || []).length, 1, 'yalnızca tek ödeme kaydı');
});
