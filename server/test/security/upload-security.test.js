// Security: dosya yukleme — isim/icerik saldirilari.
// (Temel magic-bytes ve boyut testleri integration/security.test.js te.)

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

const base = () => `http://127.0.0.1:${server.address().port}`;

async function uploadOne(fileBytes, fileName, mime, token, field = 'file') {
  const form = new FormData();
  form.append(field, new Blob([fileBytes], { type: mime }), fileName);
  const res = await fetch(`${base()}/api/upload`, {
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

async function uploadMany(files, token) {
  const form = new FormData();
  for (const f of files) {
    form.append('files', new Blob([f.bytes], { type: f.mime }), f.name);
  }
  const res = await fetch(`${base()}/api/upload/many`, {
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

const PNG = Buffer.concat([
  Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
  Buffer.from('payload'),
]);
const JPEG = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.from('payload')]);

const SAFE_NAME = /^\/uploads\/[0-9]+_[0-9a-f]{16}\.(png|jpg|gif|webp)$/;

test('uploads: path traversal dosya adi kullanilmaz, ad sunucu tarafinda uretilir', async () => {
  const u = await registerUser(server, 'Traverse');
  created.push(u.user.id);

  const res = await uploadOne(PNG, '../../etc/passwd.png', 'image/png', u.token);
  assert.equal(res.status, 201);
  assert.match(res.json.url, SAFE_NAME, 'ad sunucu tarafinda, guvenli sekilde uretiliyor');
  assert.ok(!res.json.url.includes('..'), 'yolda traversal yok');
  assert.ok(!res.json.url.includes('passwd'), 'istemci adi kullanilmiyor');
});

test('uploads: cift uzantili / unicode dosya adi temiz rastgele ada doner', async () => {
  const u = await registerUser(server, 'DblExt');
  created.push(u.user.id);

  const res = await uploadOne(JPEG, 'resim.png.jpg', 'image/jpeg', u.token);
  assert.equal(res.status, 201);
  assert.match(res.json.url, SAFE_NAME, 'dogrulanan turun uzantisi (.jpg) kullanilir');
});

test('uploads: bos dosya reddedilir', async () => {
  const u = await registerUser(server, 'Empty');
  created.push(u.user.id);

  const res = await uploadOne(Buffer.alloc(0), 'bos.png', 'image/png', u.token);
  assert.equal(res.status, 400);
  assert.equal(res.json.error.code, 'unsupported_file_type');
});

test('uploads/many: biri gecersizse hicbiri yazilmaz (hepsi veya hicbiri)', async () => {
  const u = await registerUser(server, 'ManyBad');
  created.push(u.user.id);

  const res = await uploadMany(
    [
      { bytes: PNG, mime: 'image/png', name: 'iyi.png' },
      { bytes: Buffer.from('<script>alert(1)</script>'), mime: 'image/png', name: 'koty.png' },
    ],
    u.token
  );
  assert.equal(res.status, 400);
  assert.equal(res.json.error.code, 'unsupported_file_type');
  assert.equal(res.json.urls, undefined, 'kismi yukleme olmaz');
});

test('uploads/many: tamami gecerliyse tum dosyalar yazilir', async () => {
  const u = await registerUser(server, 'ManyOk');
  created.push(u.user.id);

  const res = await uploadMany(
    [
      { bytes: PNG, mime: 'image/png', name: 'a.png' },
      { bytes: JPEG, mime: 'image/jpeg', name: 'b.jpg' },
    ],
    u.token
  );
  assert.equal(res.status, 201);
  assert.equal(res.json.urls.length, 2);
  for (const url of res.json.urls) assert.match(url, SAFE_NAME);
});
