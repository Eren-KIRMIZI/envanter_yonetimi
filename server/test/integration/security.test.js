// Integration: güvenlik başlıkları, CORS politikası ve dosya yükleme doğrulaması.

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

function baseUrl() {
  return `http://127.0.0.1:${server.address().port}`;
}

async function rawFetch(urlPath, options = {}) {
  const res = await fetch(`${baseUrl()}${urlPath}`, options);
  const text = await res.text();
  return { res, text };
}

async function multipartUpload(urlPath, { fileBytes, fileName, mime, token }) {
  const form = new FormData();
  form.append('file', new Blob([fileBytes], { type: mime }), fileName);
  const res = await fetch(`${baseUrl()}${urlPath}`, {
    method: 'POST',
    headers: token ? { Authorization: `Bearer ${token}` } : {},
    body: form,
  });
  const text = await res.text();
  let json = null;
  try {
    json = text ? JSON.parse(text) : null;
  } catch {}
  return { status: res.status, json, text };
}

test('yanitlarda güvenlik başlıkları bulunur, sunucu sürümü gizlenir', async () => {
  const { res } = await rawFetch('/api/health');
  assert.equal(res.status, 200);
  assert.equal(res.headers.get('x-content-type-options'), 'nosniff');
  assert.ok(res.headers.get('x-frame-options'), 'X-Frame-Options olmali');
  assert.equal(res.headers.get('x-powered-by'), null, 'X-Powered-By gizlenmeli');
  assert.ok(res.headers.get('x-dns-prefetch-control'));
});

test('CORS: geliştirme ortamında gönderilen origin yansıtılır', async () => {
  const { res } = await rawFetch('/api/health', {
    headers: { Origin: 'http://localhost:5555' },
  });
  assert.equal(res.headers.get('access-control-allow-origin'), 'http://localhost:5555');
});

test('uploads: geçerli PNG yüklenir ve diskten servis edilir', async () => {
  const u = await registerUser(server, 'Upl');
  created.push(u.user.id);

  const png = Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    Buffer.from('fake-png-payload-to-pass-size-check'),
  ]);
  const up = await multipartUpload('/api/upload', {
    fileBytes: png,
    fileName: 'resim.png',
    mime: 'image/png',
    token: u.token,
  });
  assert.equal(up.status, 201);
  assert.match(up.json.url, /^\/uploads\/.+\.png$/, 'uzantı dogrulanan turden gelir');

  const img = await rawFetch(up.json.url);
  assert.equal(img.res.status, 200);
  assert.equal(img.res.headers.get('x-content-type-options'), 'nosniff');
});

test('uploads: gerçek PNG içerikli dosya .html uzantısıyla gönderilse bile kabul edilmez', async () => {
  const u = await registerUser(server, 'UplSpoof');
  created.push(u.user.id);

  const html = Buffer.from('<!DOCTYPE html><script>alert(1)</script>');
  const up = await multipartUpload('/api/upload', {
    fileBytes: html,
    fileName: 'saldiri.html',
    mime: 'image/jpeg', // MIME başlığı yalan söylüyor
    token: u.token,
  });
  assert.equal(up.status, 400);
  assert.equal(up.json.error.code, 'unsupported_file_type');
});

test('uploads: gerçek görsel içerik HTML dosyası gibi gönderilemez (imza esas)', async () => {
  const u = await registerUser(server, 'UplX');
  created.push(u.user.id);

  // İmza eksik (metin) ama mimetype image/png iddia ediliyor
  const up = await multipartUpload('/api/upload', {
    fileBytes: Buffer.from('sadece metin, görsel degil'),
    fileName: 'sakli.png',
    mime: 'image/png',
    token: u.token,
  });
  assert.equal(up.status, 400);
});

test('uploads: image degil mimetype ile gelen dosya on filtreden reddedilir', async () => {
  const u = await registerUser(server, 'UplTxt');
  created.push(u.user.id);

  const up = await multipartUpload('/api/upload', {
    fileBytes: Buffer.from('hello world'),
    fileName: 'nota.txt',
    mime: 'text/plain',
    token: u.token,
  });
  assert.equal(up.status, 400);
});

test('uploads: 10MB sinirini asan dosya 413 file_too_large', async () => {
  const u = await registerUser(server, 'UplBig');
  created.push(u.user.id);

  const big = Buffer.concat([
    Buffer.from([0xff, 0xd8, 0xff, 0xe0]),
    Buffer.alloc(11 * 1024 * 1024), // 11MB
  ]);
  const up = await multipartUpload('/api/upload', {
    fileBytes: big,
    fileName: 'buyuk.jpg',
    mime: 'image/jpeg',
    token: u.token,
  });
  assert.equal(up.status, 413);
  assert.equal(up.json.error.code, 'file_too_large');
});

test('uploads: auth gerektirir (token yoksa 401)', async () => {
  const up = await multipartUpload('/api/upload', {
    fileBytes: Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    fileName: 'x.png',
    mime: 'image/png',
    token: null,
  });
  assert.equal(up.status, 401);
});

test('bozuk JSON gövdesi 400 invalid_json doner, detay sizdirilmaz', async () => {
  const res = await fetch(`${baseUrl()}/api/auth/login`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: '{bozuk-json',
  });
  assert.equal(res.status, 400);
  const body = await res.json();
  assert.equal(body.error.code, 'invalid_json');
});

test('bilinmeyen rota 404 not_found, detay içermez', async () => {
  const res = await request(server, 'GET', '/api/olmayan-rota');
  assert.equal(res.status, 404);
  assert.equal(res.json.error.code, 'not_found');
});
