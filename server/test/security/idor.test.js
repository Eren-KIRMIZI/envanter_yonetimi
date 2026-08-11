// Security: IDOR (Insecure Direct Object Reference) saldirilari.
// Business B, A nin kayit id lerini tahmin ederek okuma/yazma yapmaya calisir;
// tum istekler 404 ile reddedilmeli, hicbir veri sizdirilmamali.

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
  assert.equal(u.status, 200, `${prefix} kaydi basarili olmali`);
  created.push(u.user.id);
  return u;
}

async function createAppointment(businessId) {
  const future = new Date(Date.now() + 86400000);
  future.setMilliseconds(future.getMilliseconds() + Math.floor(Math.random() * 999));
  return request(server, 'POST', '/api/appointments', {
    body: {
      businessId,
      customerName: 'IDOR Musteri',
      appointmentDate: future.toISOString(),
    },
  });
}

test('Business B, A nin tahmin edilebilir id leriyle hicbir kaynağına erisemez', async () => {
  const a = await register('IdorA');
  const b = await register('IdorB');

  // --- A veri uretir ---------------------------------------------------------
  const prod = await request(server, 'POST', '/api/products', {
    token: a.token,
    body: { name: 'A Gizli Urun', price: 30, stock: 10 },
  });
  assert.equal(prod.status, 201);
  const pid = prod.json.id;

  const sale = await request(server, 'POST', '/api/sales', {
    token: a.token,
    body: { productId: pid, productName: 'A Gizli Urun', quantity: 1, unitPrice: 30 },
  });
  assert.equal(sale.status, 201);
  const saleId = sale.json.id;

  const credit = await request(server, 'POST', '/api/credits', {
    token: a.token,
    body: { customerName: 'A Borclu', totalAmount: 250 },
  });
  assert.equal(credit.status, 201);
  const creditId = credit.json.id;

  const note = await request(server, 'POST', '/api/notes', {
    token: a.token,
    body: { title: 'A Gizli Not', content: 'sadece A' },
  });
  assert.equal(note.status, 201);
  const noteId = note.json.id;

  const appt = await createAppointment(a.user.id);
  assert.equal(appt.status, 201);
  const apptId = appt.json.id;

  // --- B saldirilari: okuma ----------------------------------------------------
  const moves = await request(server, 'GET', `/api/products/${pid}/movements`, {
    token: b.token,
  });
  assert.equal(moves.status, 404, 'B, A urununun hareketlerini okumamali');

  const stats = await request(server, 'GET', `/api/sales/product/${pid}/stats`, {
    token: b.token,
  });
  assert.equal(stats.status, 200);
  assert.equal(stats.json.weekly.quantity, 0, 'B, A satis istatistiklerini gormemeli');

  const byProduct = await request(server, 'GET', `/api/sales/product/${pid}`, {
    token: b.token,
  });
  assert.equal(byProduct.status, 200);
  assert.equal(byProduct.json.length, 0, 'B, A satislarini urun uzerinden gormemeli');

  // --- B saldirilari: yazma ------------------------------------------------------
  const updProd = await request(server, 'PUT', `/api/products/${pid}`, {
    token: b.token,
    body: { name: 'Calindi' },
  });
  assert.equal(updProd.status, 404);

  const stockUpd = await request(server, 'POST', `/api/products/${pid}/stock`, {
    token: b.token,
    body: { stock: 999 },
  });
  assert.equal(stockUpd.status, 404);

  const refund = await request(server, 'POST', `/api/sales/${saleId}/refund`, {
    token: b.token,
    body: { reason: 'izinsiz' },
  });
  assert.equal(refund.status, 404, 'B, A satisini iade edememeli');

  const pay = await request(server, 'POST', `/api/credits/${creditId}/payments`, {
    token: b.token,
    body: { amount: 1 },
  });
  assert.equal(pay.status, 404, 'B, A veresiyesine odeme ekleyememeli');

  const updCredit = await request(server, 'PUT', `/api/credits/${creditId}`, {
    token: b.token,
    body: { customerName: 'IDOR', totalAmount: 1 },
  });
  assert.equal(updCredit.status, 404);

  const updNote = await request(server, 'PUT', `/api/notes/${noteId}`, {
    token: b.token,
    body: { content: 'calindi' },
  });
  assert.equal(updNote.status, 404, 'B, A notunu degistirememeli');

  const updAppt = await request(server, 'PUT', `/api/appointments/${apptId}/status`, {
    token: b.token,
    body: { status: 'confirmed' },
  });
  assert.equal(updAppt.status, 404, 'B, A randevusunu yonetememeli');

  // Randevu silme: yanit 200 donse bile A nin kaydi duruyor olmali.
  const delAppt = await request(server, 'DELETE', `/api/appointments/${apptId}`, {
    token: b.token,
  });
  assert.equal(delAppt.status, 200);
  const aAppts = await request(server, 'GET', '/api/appointments', { token: a.token });
  assert.ok(
    aAppts.json.some((r) => r.id === apptId),
    'B nin randevu silme istegi A randevusuna dokunmamali'
  );

  // --- Favoriler: baska isletmenin urunu favorilere eklenemez -----------------------
  const favForeign = await request(server, 'POST', `/api/favorites/${pid}`, {
    token: b.token,
  });
  assert.equal(favForeign.status, 404, 'B, A urununu favorileyememeli');

  const favSelf = await request(server, 'POST', `/api/favorites/${pid}`, {
    token: a.token,
  });
  assert.equal(favSelf.status, 200, 'pozitif kontrol: A kendi urununu favoriler');

  const bFavs = await request(server, 'GET', '/api/favorites', { token: b.token });
  assert.equal(bFavs.json.length, 0, 'B nin favori listesi A urununu icermemeli');

  const aFavs = await request(server, 'GET', '/api/favorites', { token: a.token });
  assert.equal(aFavs.json.length, 1, 'A kendi favorisini gormeli');
});

test('Business B nin dashboard u A nin satisini yansitmaz', async () => {
  const a = await register('DashA');
  const b = await register('DashB');

  const prod = await request(server, 'POST', '/api/products', {
    token: a.token,
    body: { name: 'Pahali', price: 777, stock: 10 },
  });
  const sale = await request(server, 'POST', '/api/sales', {
    token: a.token,
    body: { productId: prod.json.id, productName: 'Pahali', quantity: 1, unitPrice: 777 },
  });
  assert.equal(sale.status, 201);

  const aDash = await request(server, 'GET', '/api/dashboard/summary', { token: a.token });
  assert.equal(aDash.json.today.amount, 777, 'A kendi cironu gormeli');

  const bDash = await request(server, 'GET', '/api/dashboard/summary', { token: b.token });
  assert.equal(bDash.json.today.amount, 0, 'B nin ciro su A nin satisiyla artmamali');
});

test('gecersiz ve olmayan id ler 404 verir, detay sizdirmaz', async () => {
  const b = await register('BadId');

  const bad = await request(server, 'PUT', '/api/products/abc', {
    token: b.token,
    body: { name: 'x' },
  });
  assert.equal(bad.status, 404);

  const huge = await request(server, 'GET', '/api/products/999999999/movements', {
    token: b.token,
  });
  assert.equal(huge.status, 404);

  const nope = await request(server, 'POST', '/api/sales/987654/refund', {
    token: b.token,
    body: {},
  });
  assert.equal(nope.status, 404);

  const neg = await request(server, 'POST', '/api/favorites/-5', { token: b.token });
  assert.equal(neg.status, 404, 'negatif urun id favorilenemez');
});
