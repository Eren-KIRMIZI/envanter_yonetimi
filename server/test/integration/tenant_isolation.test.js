// Integration: multi-tenant güvenlik.
// Business A veri üretir; Business B A'nın verisini göremez ve değiştiremez.
// Aynı zamanda pozitif kontrol: A kendi verisini görebilir.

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

async function register(prefix) {
  const u = await registerUser(server, prefix);
  assert.equal(u.status, 200, `${prefix} kaydı başarılı olmalı`);
  created.push(u.user.id);
  return u;
}

test('Business B, Business A nın verisini göremez ve değiştiremez', async () => {
  const a = await register('TenantA');
  const b = await register('TenantB');

  // --- A kendi verilerini üretir -------------------------------------------
  const prod = await request(server, 'POST', '/api/products', {
    token: a.token,
    body: { name: 'A Urunu', price: 20, stock: 50, minStock: 5 },
  });
  assert.equal(prod.status, 201);
  const pid = prod.json.id;

  const sale = await request(server, 'POST', '/api/sales', {
    token: a.token,
    body: { productId: pid, productName: 'A Urunu', quantity: 5, unitPrice: 20 },
  });
  assert.equal(sale.status, 201);
  const saleId = sale.json.id;

  const credit = await request(server, 'POST', '/api/credits', {
    token: a.token,
    body: { customerName: 'A Musteri', totalAmount: 100 },
  });
  assert.equal(credit.status, 201);
  const creditId = credit.json.id;

  const note = await request(server, 'POST', '/api/notes', {
    token: a.token,
    body: { title: 'A Gizli Not', content: 'sadece A' },
  });
  assert.equal(note.status, 201);
  const noteId = note.json.id;

  // --- Pozitif kontrol: A kendi verisini görür ------------------------------
  const aProducts = await request(server, 'GET', '/api/products', { token: a.token });
  assert.ok(aProducts.json.some((p) => p.id === pid), 'A kendi ürününü görmeli');

  const aSales = await request(server, 'GET', '/api/sales', { token: a.token });
  assert.ok(aSales.json.some((s) => s.id === saleId), 'A kendi satışını görmeli');

  const aCredits = await request(server, 'GET', '/api/credits', { token: a.token });
  assert.ok(aCredits.json.some((c) => c.id === creditId), 'A kendi veresiyesini görmeli');

  // --- B: ürünler -----------------------------------------------------------
  const bProducts = await request(server, 'GET', '/api/products', { token: b.token });
  assert.equal(bProducts.status, 200);
  assert.ok(
    !bProducts.json.some((p) => p.id === pid),
    'B, A ürününü kendi listesinde görmemeli'
  );

  const upd = await request(server, 'PUT', `/api/products/${pid}`, {
    token: b.token,
    body: { name: 'Calinti' },
  });
  assert.equal(upd.status, 404, 'B, A ürününü güncelleyememeli');

  const stock = await request(server, 'POST', `/api/products/${pid}/stock`, {
    token: b.token,
    body: { stock: 999 },
  });
  assert.equal(stock.status, 404, 'B, A ürününün stokunu değiştirememeli');

  const moves = await request(server, 'GET', `/api/products/${pid}/movements`, {
    token: b.token,
  });
  assert.equal(moves.status, 404, 'B, A ürününün hareketlerini görememeli');

  const del = await request(server, 'DELETE', `/api/products/${pid}`, { token: b.token });
  assert.equal(del.status, 200);
  const afterDel = await request(server, 'GET', '/api/products', { token: a.token });
  assert.ok(
    afterDel.json.some((p) => p.id === pid),
    'B nin silme isteği A ürününe dokunmamalı'
  );

  // --- B: satışlar -----------------------------------------------------------
  const bSales = await request(server, 'GET', '/api/sales', { token: b.token });
  assert.ok(!bSales.json.some((s) => s.id === saleId), 'B, A satışını görmemeli');

  const bRecent = await request(server, 'GET', '/api/sales/recent', { token: b.token });
  assert.ok(!bRecent.json.some((s) => s.id === saleId), 'B, A satışını recent ta görmemeli');

  const refund = await request(server, 'POST', `/api/sales/${saleId}/refund`, {
    token: b.token,
    body: { reason: 'izinsiz' },
  });
  assert.equal(refund.status, 404, 'B, A satışını iade edememeli');

  // --- B: veresiye ------------------------------------------------------------
  const bCredits = await request(server, 'GET', '/api/credits', { token: b.token });
  assert.ok(!bCredits.json.some((c) => c.id === creditId), 'B, A veresiyesini görmemeli');

  const pay = await request(server, 'POST', `/api/credits/${creditId}/payments`, {
    token: b.token,
    body: { amount: 1 },
  });
  assert.equal(pay.status, 404, 'B, A veresiyesine ödeme ekleyememeli');

  const updCred = await request(server, 'PUT', `/api/credits/${creditId}`, {
    token: b.token,
    body: { customerName: 'IDOR', totalAmount: 1 },
  });
  assert.equal(updCred.status, 404, 'B, A veresiyesini güncelleyememeli');

  // --- B: notlar --------------------------------------------------------------
  const bNotes = await request(server, 'GET', '/api/notes', { token: b.token });
  assert.ok(!bNotes.json.some((n) => n.id === noteId), 'B, A notunu görmemeli');

  const updNote = await request(server, 'PUT', `/api/notes/${noteId}`, {
    token: b.token,
    body: { content: 'calindi' },
  });
  assert.equal(updNote.status, 404, 'B, A notunu güncelleyememeli');

  const delNote = await request(server, 'DELETE', `/api/notes/${noteId}`, { token: b.token });
  assert.equal(delNote.status, 200);
  const afterNoteDel = await request(server, 'GET', '/api/notes', { token: a.token });
  assert.ok(
    afterNoteDel.json.some((n) => n.id === noteId),
    'B nin not silme isteği A notuna dokunmamalı'
  );

  // --- B: dashboard kendi verisiyle çalışır ------------------------------------
  const bDash = await request(server, 'GET', '/api/dashboard/summary', { token: b.token });
  assert.equal(bDash.status, 200);
});

test('Business B, A nın satış istatistiklerine erişemez', async () => {
  const a = await register('StatA');
  const b = await register('StatB');

  const prod = await request(server, 'POST', '/api/products', {
    token: a.token,
    body: { name: 'Stat Urun', price: 10, stock: 10 },
  });
  const sale = await request(server, 'POST', '/api/sales', {
    token: a.token,
    body: { productId: prod.json.id, productName: 'Stat Urun', quantity: 2, unitPrice: 10 },
  });
  assert.equal(sale.status, 201);

  // B, A ürününün satış istatistiklerine ulaşamaz
  const stats = await request(server, 'GET', `/api/sales/product/${prod.json.id}/stats`, {
    token: b.token,
  });
  assert.equal(stats.status, 200);
  assert.equal(stats.json.weekly.quantity, 0, 'B, A satış istatistiğini görmemeli');
});
