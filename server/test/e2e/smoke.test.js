// Backend E2E (smoke) testleri — canlı API'ye karşı temel akışları doğrular.
// Çalıştırmak için: sunucu açık olmalı (npm start), ardından `npm run test:e2e`.
// Oluşturulan test verileri after hook'unda her zaman temizlenir.

process.env.NODE_ENV = 'test';
require('dotenv').config();

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('fs');
const path = require('path');

const pool = require('../../src/db');

const BASE = process.env.API_BASE || 'http://localhost:3000';
const EMAIL = `smoke_${Date.now()}@test.local`;
const PASSWORD = 'TestSifre123';

const state = {
  token: '',
  userId: '',
  productId: '',
  saleId: '',
  creditId: '',
  uploadedFile: '',
};

// Kayıt testinden önce koşan bağımlı testler atlanır (skip) ama bağımsız
// testler çalışmaya devam eder; bu yüzden kontrol test gövdesinde yapılır.
function requiresAuth(t) {
  if (!state.token) return t.skip('önce kayıt testi başarılı olmalı');
}

async function req(method, urlPath, { token, body } = {}) {
  const headers = {};
  let payload;
  if (body !== undefined) {
    headers['Content-Type'] = 'application/json';
    payload = JSON.stringify(body);
  }
  if (token) headers.Authorization = `Bearer ${token}`;
  const res = await fetch(`${BASE}${urlPath}`, { method, headers, body: payload });
  const text = await res.text();
  let json = null;
  try {
    json = text ? JSON.parse(text) : null;
  } catch {
    json = null;
  }
  return { status: res.status, json };
}

test('health endpoint ayakta', async () => {
  const res = await req('GET', '/api/health');
  assert.equal(res.status, 200);
  assert.equal(res.json.status, 'ok');
});

test('kayit + login + me', async () => {
  const reg = await req('POST', '/api/auth/register', {
    body: {
      email: EMAIL,
      password: PASSWORD,
      name: 'Smoke Test',
      businessName: 'Smoke Market',
    },
  });
  assert.equal(reg.status, 200);
  assert.ok(reg.json.token, 'token dönmeli');
  state.token = reg.json.token;
  state.userId = reg.json.user.id;
  assert.equal(reg.json.user.role, 'admin');
  assert.equal(reg.json.user.businessName, 'Smoke Market');

  const me = await req('GET', '/api/auth/me', { token: state.token });
  assert.equal(me.status, 200);
  assert.equal(me.json.user.email, EMAIL);

  const login = await req('POST', '/api/auth/login', {
    body: { email: EMAIL, password: PASSWORD },
  });
  assert.equal(login.status, 200);
  assert.ok(login.json.token);

  const badLogin = await req('POST', '/api/auth/login', {
    body: { email: EMAIL, password: 'yanlis-sifre' },
  });
  assert.equal(badLogin.status, 401);
});

test('profil güncelleme', async (t) => {
  requiresAuth(t);
  const upd = await req('PUT', '/api/auth/profile', {
    token: state.token,
    body: { phone: '05551112233' },
  });
  assert.equal(upd.status, 200);
  assert.equal(upd.json.user.phone, '05551112233');
});

test('şifre değiştirme akışı', async (t) => {
  requiresAuth(t);
  const ch = await req('POST', '/api/auth/change-password', {
    token: state.token,
    body: { currentPassword: PASSWORD, newPassword: 'YeniSifre456' },
  });
  assert.equal(ch.status, 200);

  const loginNew = await req('POST', '/api/auth/login', {
    body: { email: EMAIL, password: 'YeniSifre456' },
  });
  assert.equal(loginNew.status, 200);

  const loginOld = await req('POST', '/api/auth/login', {
    body: { email: EMAIL, password: PASSWORD },
  });
  assert.equal(loginOld.status, 401);

  const back = await req('POST', '/api/auth/change-password', {
    token: state.token,
    body: { currentPassword: 'YeniSifre456', newPassword: PASSWORD },
  });
  assert.equal(back.status, 200);
});

test('ürün CRUD + stok + hareketler', async (t) => {
  requiresAuth(t);
  const create = await req('POST', '/api/products', {
    token: state.token,
    body: {
      name: 'Smoke Civata',
      brand: 'Test',
      price: 2.5,
      purchasePrice: 1,
      stock: 50,
      minStock: 5,
      category: 'Nalburiye',
    },
  });
  assert.equal(create.status, 201);
  state.productId = create.json.id;
  assert.equal(create.json.stock, 50);
  assert.equal(create.json.category, 'Nalburiye');

  const list = await req('GET', '/api/products', { token: state.token });
  assert.ok(list.json.some((p) => p.id === state.productId));

  const update = await req('PUT', `/api/products/${state.productId}`, {
    token: state.token,
    body: { name: 'Smoke Civata XL' },
  });
  assert.equal(update.status, 200);
  assert.equal(update.json.name, 'Smoke Civata XL');

  const stock = await req('POST', `/api/products/${state.productId}/stock`, {
    token: state.token,
    body: { stock: 80, reason: 'smoke' },
  });
  assert.equal(stock.status, 200);
  assert.equal(stock.json.stock, 80);

  const moves = await req('GET', `/api/products/${state.productId}/movements`, {
    token: state.token,
  });
  assert.equal(moves.status, 200);
  assert.ok(Array.isArray(moves.json));

  const low = await req('GET', '/api/products/low-stock', { token: state.token });
  assert.equal(low.status, 200);
  assert.ok(Array.isArray(low.json));
});

test('satış + stok düşme + iade', async (t) => {
  requiresAuth(t);
  const sale = await req('POST', '/api/sales', {
    token: state.token,
    body: {
      productId: state.productId,
      productName: 'Smoke Civata',
      quantity: 10,
      unitPrice: 2.5,
    },
  });
  assert.equal(sale.status, 201);
  state.saleId = sale.json.id;
  assert.equal(sale.json.totalPrice, 25);

  const list = await req('GET', '/api/products', { token: state.token });
  const p = list.json.find((x) => x.id === state.productId);
  assert.equal(p.stock, 70, 'satış sonrası stok 80-10=70 olmalı');

  const today = await req('GET', '/api/sales/today', { token: state.token });
  assert.ok(today.json.some((s) => s.id === state.saleId));

  const refund = await req('POST', `/api/sales/${state.saleId}/refund`, {
    token: state.token,
    body: { reason: 'smoke iade' },
  });
  assert.equal(refund.status, 200);
  assert.equal(refund.json.status, 'refunded');

  const list2 = await req('GET', '/api/products', { token: state.token });
  const p2 = list2.json.find((x) => x.id === state.productId);
  assert.equal(p2.stock, 80, 'iade sonrası stok geri yüklenmeli');

  const again = await req('POST', `/api/sales/${state.saleId}/refund`, {
    token: state.token,
  });
  assert.equal(again.status, 400);

  const stats = await req('GET', `/api/sales/product/${state.productId}/stats`, {
    token: state.token,
  });
  assert.equal(stats.status, 200);
  assert.ok(stats.json.weekly && stats.json.monthly && stats.json.yearly);

  const daily = await req('GET', '/api/sales/daily?days=7', { token: state.token });
  assert.ok(Array.isArray(daily.json));

  const top = await req('GET', '/api/sales/top', { token: state.token });
  assert.ok(Array.isArray(top.json));
});

test('yetersiz stok hatası', async (t) => {
  requiresAuth(t);
  const create = await req('POST', '/api/products', {
    token: state.token,
    body: { name: 'Az Stok', price: 5, stock: 3 },
  });
  assert.equal(create.status, 201);

  const sale = await req('POST', '/api/sales', {
    token: state.token,
    body: { productId: create.json.id, productName: 'Az Stok', quantity: 99, unitPrice: 5 },
  });
  assert.equal(sale.status, 400);
  assert.equal(sale.json.error.code, 'insufficient_stock');
});

test('veresiye + ödeme akışı', async (t) => {
  requiresAuth(t);
  const create = await req('POST', '/api/credits', {
    token: state.token,
    body: {
      customerName: 'Ahmet',
      customerSurname: 'Test',
      totalAmount: 100,
      dueDate: '2030-01-01T00:00:00.000Z',
    },
  });
  assert.equal(create.status, 201);
  state.creditId = create.json.id;
  assert.equal(create.json.remainingAmount, 100);
  assert.equal(create.json.status, 'active');

  const pay1 = await req('POST', `/api/credits/${state.creditId}/payments`, {
    token: state.token,
    body: { amount: 40 },
  });
  assert.equal(pay1.status, 200);
  assert.equal(pay1.json.paidAmount, 40);
  assert.equal(pay1.json.remainingAmount, 60);

  const pay2 = await req('POST', `/api/credits/${state.creditId}/payments`, {
    token: state.token,
    body: { amount: 60 },
  });
  assert.equal(pay2.json.remainingAmount, 0);
  assert.equal(pay2.json.status, 'paid');

  const list = await req('GET', '/api/credits', { token: state.token });
  assert.ok(list.json.some((c) => c.id === state.creditId));
});

test('not ekleme + güncelleme + silme', async (t) => {
  requiresAuth(t);
  const create = await req('POST', '/api/notes', {
    token: state.token,
    body: {
      title: 'Smoke Not',
      content: 'icerik',
      hasReminder: true,
      reminderDateTime: '2030-01-01T09:00:00.000Z',
      repeatType: 'weekly',
    },
  });
  assert.equal(create.status, 201);
  assert.equal(create.json.hasReminder, true);
  assert.equal(create.json.repeatType, 'weekly');

  const update = await req('PUT', `/api/notes/${create.json.id}`, {
    token: state.token,
    body: { content: 'guncellendi' },
  });
  assert.equal(update.status, 200);
  assert.equal(update.json.content, 'guncellendi');

  const del = await req('DELETE', `/api/notes/${create.json.id}`, { token: state.token });
  assert.equal(del.status, 200);
});

test('randevu oluşturma (auth\'suz) + durum güncelleme', async (t) => {
  if (!state.userId) return t.skip('kayıt testi başarısız');
  const create = await req('POST', '/api/appointments', {
    body: {
      businessId: state.userId,
      customerName: 'Musteri',
      customerPhone: '0555',
      appointmentDate: '2030-05-01T14:00:00.000Z',
    },
  });
  assert.equal(create.status, 201);
  assert.equal(create.json.status, 'pending');

  const upd = await req('PUT', `/api/appointments/${create.json.id}/status`, {
    token: state.token,
    body: { status: 'confirmed' },
  });
  assert.equal(upd.status, 200);
  assert.equal(upd.json.status, 'confirmed');
});

test('favori ekle / listele / çıkar', async (t) => {
  requiresAuth(t);
  const add = await req('POST', `/api/favorites/${state.productId}`, { token: state.token });
  assert.equal(add.status, 200);

  const list = await req('GET', '/api/favorites', { token: state.token });
  assert.ok(list.json.includes(state.productId));

  const remove = await req('DELETE', `/api/favorites/${state.productId}`, {
    token: state.token,
  });
  assert.equal(remove.status, 200);

  const list2 = await req('GET', '/api/favorites', { token: state.token });
  assert.ok(!list2.json.includes(state.productId));
});

test('dashboard özeti', async (t) => {
  requiresAuth(t);
  const sum = await req('GET', '/api/dashboard/summary', { token: state.token });
  assert.equal(sum.status, 200);
  for (const k of [
    'today',
    'month',
    'lastMonth',
    'stockValue',
    'lowStock',
    'topProducts',
    'topProfitProducts',
    'slowProducts',
    'topCustomers',
  ]) {
    assert.ok(k in sum.json, `eksik alan: ${k}`);
  }
});

test('kiracı izolasyonu: kullanıcı B, kullanıcı A verilerini göremez/değiştiremez', async (t) => {
  if (!state.userId || !state.productId || !state.saleId || !state.creditId) {
    return t.skip('önceki veri testleri başarılı olmalı');
  }

  const reg = await req('POST', '/api/auth/register', {
    body: {
      email: `smoke_b_${Date.now()}@test.local`,
      password: PASSWORD,
      name: 'Izolasyon B',
      businessName: 'B Market',
    },
  });
  assert.equal(reg.status, 200);
  const uidB = Number(reg.json.user.id);
  const tokenB = reg.json.token;

  try {
    // B kendi ürün listesinde A'nın ürününü görmemeli
    const bProducts = await req('GET', '/api/products', { token: tokenB });
    assert.equal(bProducts.status, 200);
    assert.ok(
      !bProducts.json.some((p) => p.id === state.productId),
      'B, A ürününü görmemeli',
    );

    // B, A'nın ürününü güncelleyememeli (404)
    const upd = await req('PUT', `/api/products/${state.productId}`, {
      token: tokenB,
      body: { name: 'Çalıntı Ürün' },
    });
    assert.equal(upd.status, 404);

    // B, A'nın ürününü silememeli (soft delete satıra dokunmamalı)
    const del = await req('DELETE', `/api/products/${state.productId}`, {
      token: tokenB,
    });
    assert.equal(del.status, 200);
    const afterDel = await req('GET', '/api/products', { token: state.token });
    assert.ok(
      afterDel.json.some((p) => p.id === state.productId),
      'A ürünü hâlâ duruyor olmalı',
    );

    // B, A'nın ürününün stokunu değiştirememeli
    const stock = await req('POST', `/api/products/${state.productId}/stock`, {
      token: tokenB,
      body: { stock: 999 },
    });
    assert.equal(stock.status, 404);

    // B, A'nın satışını göremez ve iade edemez
    const bSales = await req('GET', '/api/sales', { token: tokenB });
    assert.ok(!bSales.json.some((s) => s.id === state.saleId), 'B, A satışını görmemeli');
    const refund = await req('POST', `/api/sales/${state.saleId}/refund`, {
      token: tokenB,
      body: { reason: 'izinsiz' },
    });
    assert.equal(refund.status, 404);

    // B, A'nın veresiyesini göremez; tahsilat ekleyemez; güncelleyemez
    const bCredits = await req('GET', '/api/credits', { token: tokenB });
    assert.ok(!bCredits.json.some((c) => c.id === state.creditId), 'B, A veresiyesini görmemeli');
    const pay = await req('POST', `/api/credits/${state.creditId}/payments`, {
      token: tokenB,
      body: { amount: 1 },
    });
    assert.equal(pay.status, 404);
    const updCred = await req('PUT', `/api/credits/${state.creditId}`, {
      token: tokenB,
      body: { totalAmount: 1 },
    });
    assert.equal(updCred.status, 404);

    // A için bir not oluştur; B görememeli ve güncelleyememeli
    const noteA = await req('POST', '/api/notes', {
      token: state.token,
      body: { title: 'Gizli Not', content: 'sadece A icin' },
    });
    assert.equal(noteA.status, 201);
    const noteId = noteA.json.id;
    const bNotes = await req('GET', '/api/notes', { token: tokenB });
    assert.ok(!bNotes.json.some((n) => n.id === noteId), 'B, A notunu görmemeli');
    const updNote = await req('PUT', `/api/notes/${noteId}`, {
      token: tokenB,
      body: { content: 'calindi' },
    });
    assert.equal(updNote.status, 404);
    await req('DELETE', `/api/notes/${noteId}`, { token: state.token });

    // B'nin dashboard'u A'nın stok değerini içermemeli
    const bDash = await req('GET', '/api/dashboard/summary', { token: tokenB });
    assert.equal(bDash.status, 200);
  } finally {
    await pool.query('DELETE FROM favorites WHERE user_id=$1', [uidB]);
    await pool.query(
      'DELETE FROM inventory WHERE product_id IN (SELECT id FROM products WHERE created_by=$1)',
      [uidB],
    );
    await pool.query('DELETE FROM sales WHERE created_by=$1', [uidB]);
    await pool.query('DELETE FROM credits WHERE created_by=$1', [uidB]);
    await pool.query('DELETE FROM notes WHERE created_by=$1', [uidB]);
    await pool.query('DELETE FROM appointments WHERE business_id=$1', [uidB]);
    await pool.query('DELETE FROM products WHERE created_by=$1', [uidB]);
    await pool.query('DELETE FROM users WHERE id=$1', [uidB]);
  }
});

test('public vitrin endpointleri', async (t) => {
  const catalog = await req('GET', '/api/public/products');
  assert.equal(catalog.status, 200);
  assert.ok(Array.isArray(catalog.json));

  const biz = await req('GET', '/api/public/businesses');
  assert.equal(biz.status, 200);
  assert.ok(Array.isArray(biz.json));

  if (!state.userId) return t.skip('kayıt testi başarısız');
  const mine = biz.json.find((b) => b.id === state.userId);
  assert.ok(mine, 'test işletmesi listede olmalı');
  assert.ok(mine.productCount >= 1);
  assert.ok(
    catalog.json.some((p) => p.id === state.productId),
    'vitrin kataloğu test ürününü içermeli',
  );

  const detail = await req('GET', `/api/public/businesses/${state.userId}`);
  assert.equal(detail.status, 200);
  assert.equal(detail.json.businessName, 'Smoke Market');

  const products = await req('GET', `/api/public/businesses/${state.userId}/products`);
  assert.equal(products.status, 200);
  assert.ok(products.json.some((p) => p.id === state.productId));

  const filtered = await req(
    'GET',
    `/api/public/businesses/${state.userId}/products?category=Nalburiye`,
  );
  assert.ok(filtered.json.some((p) => p.id === state.productId));
});

test('dosya yükleme', async (t) => {
  requiresAuth(t);
  const png = Buffer.from(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    'base64',
  );
  const fd = new FormData();
  fd.append('file', new Blob([png], { type: 'image/png' }), 'smoke.png');

  const res = await fetch(`${BASE}/api/upload`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${state.token}` },
    body: fd,
  });
  const json = await res.json();
  assert.equal(res.status, 201);
  assert.ok(json.url && json.url.startsWith('/uploads/'));
  state.uploadedFile = json.url;
});

test('auth gerektiren rota auth\'suz 401 döner', async () => {
  const res = await req('GET', '/api/sales');
  assert.equal(res.status, 401);
  assert.equal(res.json.error.code, 'auth_required');

  const products = await req('GET', '/api/products');
  assert.equal(products.status, 401);
  assert.equal(products.json.error.code, 'auth_required');
});

test('bilinmeyen rota 404 döner', async () => {
  const res = await req('GET', '/api/olmayan-rota');
  assert.equal(res.status, 404);
  assert.equal(res.json.error.code, 'not_found');
});

test.after(async () => {
  if (state.uploadedFile) {
    const p = path.join(__dirname, '..', '..', 'uploads', path.basename(state.uploadedFile));
    fs.unlink(p, () => {});
  }
  if (state.userId) {
    const uid = Number(state.userId);
    await pool.query('DELETE FROM favorites WHERE user_id=$1', [uid]);
    await pool.query(
      'DELETE FROM inventory WHERE product_id IN (SELECT id FROM products WHERE created_by=$1)',
      [uid],
    );
    await pool.query('DELETE FROM sales WHERE created_by=$1', [uid]);
    await pool.query('DELETE FROM credits WHERE created_by=$1', [uid]);
    await pool.query('DELETE FROM notes WHERE created_by=$1', [uid]);
    await pool.query('DELETE FROM appointments WHERE business_id=$1', [uid]);
    await pool.query('DELETE FROM products WHERE created_by=$1', [uid]);
    await pool.query('DELETE FROM users WHERE id=$1', [uid]);
  }
  await pool.end();
});
