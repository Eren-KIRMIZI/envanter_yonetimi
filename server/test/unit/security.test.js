// Unit: güvenlik katmanı — upload magic bytes, hata sızdırmama, JWT secret,
// CORS origin kararı, rate limit yapılandırması.

const test = require('node:test');
const assert = require('node:assert/strict');

const { detectImageType } = require('../../src/routes/upload');
const { errorHandler, ApiError } = require('../../src/utils/errors');
const { resolveJwtSecret } = require('../../src/middleware/auth');
const {
  corsOriginResolver,
  rateLimitConfig,
} = require('../../src/security');

// ---------------------------------------------------------------------------
// detectImageType — magic bytes doğrulama
// ---------------------------------------------------------------------------

test('detectImageType: JPEG imzasini tanir', () => {
  const buf = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46]);
  assert.deepEqual(detectImageType(buf), { type: 'jpeg', ext: '.jpg' });
});

test('detectImageType: PNG imzasini tanir', () => {
  const buf = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d]);
  assert.deepEqual(detectImageType(buf), { type: 'png', ext: '.png' });
});

test('detectImageType: GIF imzasini tanir', () => {
  const buf = Buffer.from([0x47, 0x49, 0x46, 0x38, 0x39, 0x61, 0x01, 0x00, 0x01, 0x00, 0x00, 0x00]);
  assert.deepEqual(detectImageType(buf), { type: 'gif', ext: '.gif' });
});

test('detectImageType: WEBP imzasini tanir', () => {
  const buf = Buffer.concat([
    Buffer.from('RIFF'),
    Buffer.from([0x00, 0x00, 0x00, 0x00]),
    Buffer.from('WEBP'),
  ]);
  assert.deepEqual(detectImageType(buf), { type: 'webp', ext: '.webp' });
});

test('detectImageType: HTML icerigi reddedilir (XSS onlemi)', () => {
  const buf = Buffer.from('<!DOCTYPE html><script>alert(1)</script>');
  assert.equal(detectImageType(buf), null);
});

test('detectImageType: JS / SVG / bilinmeyen icerik reddedilir', () => {
  assert.equal(detectImageType(Buffer.from('<svg xmlns="http://www.w3.org/2000/svg">')), null);
  assert.equal(detectImageType(Buffer.from('%PDF-1.7 test')), null);
  assert.equal(detectImageType(Buffer.from('MZ test exe')), null);
});

test('detectImageType: kisa/boş buffer null dondurur', () => {
  assert.equal(detectImageType(Buffer.alloc(0)), null);
  assert.equal(detectImageType(Buffer.alloc(5)), null);
  assert.equal(detectImageType(null), null);
});

// ---------------------------------------------------------------------------
// errorHandler — hassas bilgi sızdırmama + tür bazlı durum kodları
// ---------------------------------------------------------------------------

function makeRes() {
  const res = { statusCode: null, body: null };
  res.status = (code) => {
    res.statusCode = code;
    return res;
  };
  res.json = (body) => {
    res.body = body;
    return res;
  };
  return res;
}

function withNodeEnv(value, fn) {
  const prev = process.env.NODE_ENV;
  if (value === undefined) delete process.env.NODE_ENV;
  else process.env.NODE_ENV = value;
  try {
    return fn();
  } finally {
    if (prev === undefined) delete process.env.NODE_ENV;
    else process.env.NODE_ENV = prev;
  }
}

test('errorHandler: production da sql/hata detayi sizdirilmaz', () => {
  withNodeEnv('production', () => {
    const res = makeRes();
    const err = new Error('syntax error at or near "users" - secret leak detail');
    errorHandler(err, {}, res, () => {});
    assert.equal(res.statusCode, 500);
    assert.equal(res.body.error.code, 'internal_error');
    assert.equal(res.body.error.message, 'Beklenmeyen bir hata oluştu');
    assert.ok(!res.body.error.message.includes('users'), 'detay sizdirilmamali');
  });
});

test('errorHandler: test ortaminda mesaj gorunur (ayiklamayi kolaylastirir)', () => {
  withNodeEnv('test', () => {
    const res = makeRes();
    errorHandler(new Error('detayli hata'), {}, res, () => {});
    assert.equal(res.statusCode, 500);
    assert.equal(res.body.error.message, 'detayli hata');
  });
});

test('errorHandler: ApiError oldugu gibi gecer', () => {
  const res = makeRes();
  errorHandler(new ApiError(409, 'Çakışma', 'conflict'), {}, res, () => {});
  assert.equal(res.statusCode, 409);
  assert.equal(res.body.error.code, 'conflict');
});

test('errorHandler: bozuk JSON 400 invalid_json doner', () => {
  const res = makeRes();
  const err = new SyntaxError('Unexpected token');
  err.status = 400;
  err.body = {};
  errorHandler(err, {}, res, () => {});
  assert.equal(res.statusCode, 400);
  assert.equal(res.body.error.code, 'invalid_json');
});

test('errorHandler: gövde limiti asimi 413 payload_too_large', () => {
  const res = makeRes();
  errorHandler({ type: 'entity.too.large', status: 413 }, {}, res, () => {});
  assert.equal(res.statusCode, 413);
  assert.equal(res.body.error.code, 'payload_too_large');
});

test('errorHandler: multer boyut hatasi 413 file_too_large', () => {
  const res = makeRes();
  const err = new Error('File too large');
  err.name = 'MulterError';
  err.code = 'LIMIT_FILE_SIZE';
  errorHandler(err, {}, res, () => {});
  assert.equal(res.statusCode, 413);
  assert.equal(res.body.error.code, 'file_too_large');
});

test('errorHandler: multer dosya sayisi 400 too_many_files', () => {
  const res = makeRes();
  const err = new Error('Too many files');
  err.name = 'MulterError';
  err.code = 'LIMIT_FILE_COUNT';
  errorHandler(err, {}, res, () => {});
  assert.equal(res.statusCode, 400);
  assert.equal(res.body.error.code, 'too_many_files');
});

test('errorHandler: upload dogrulama hatasi kendi kodunu tasir', () => {
  const res = makeRes();
  const err = new Error('Desteklenmeyen veya bozuk dosya türü');
  err.uploadStatus = 400;
  err.uploadCode = 'unsupported_file_type';
  errorHandler(err, {}, res, () => {});
  assert.equal(res.statusCode, 400);
  assert.equal(res.body.error.code, 'unsupported_file_type');
});

test('errorHandler: bilinmeyen 4xx hatalar mesaji ile gecer', () => {
  const res = makeRes();
  const err = new Error('Sadece görsel dosyaları yüklenebilir');
  err.status = 400;
  errorHandler(err, {}, res, () => {});
  assert.equal(res.statusCode, 400);
  assert.equal(res.body.error.message, 'Sadece görsel dosyaları yüklenebilir');
});

// ---------------------------------------------------------------------------
// resolveJwtSecret — JWT secret yönetimi
// ---------------------------------------------------------------------------

test('resolveJwtSecret: production da guclu secret kabul edilir', () => {
  const r = resolveJwtSecret('production', 'x'.repeat(40));
  assert.equal(r.secret, 'x'.repeat(40));
  assert.equal(r.devFallback, false);
});

test('resolveJwtSecret: production da kisa secret reddedilir', () => {
  assert.throws(() => resolveJwtSecret('production', 'cok-kisa'), /en az 32/);
});

test('resolveJwtSecret: production da secret yoksa firlatir', () => {
  assert.throws(() => resolveJwtSecret('production', undefined), /zorunlu/);
});

test('resolveJwtSecret: gelistirmede secret yoksa dev varsayilani', () => {
  const r = resolveJwtSecret('development', undefined);
  assert.equal(r.devFallback, true);
  assert.equal(r.secret, 'stokya-dev-secret');
});

test('resolveJwtSecret: gelistirmede kisa secret kullanilabilir', () => {
  const r = resolveJwtSecret('development', 'kisa');
  assert.equal(r.secret, 'kisa');
  assert.equal(r.devFallback, false);
});

// ---------------------------------------------------------------------------
// corsOriginResolver — CORS politikası
// ---------------------------------------------------------------------------

test('cors: production + CORS_ORIGINS yoksa cross-origin kapalidir', () => {
  assert.equal(corsOriginResolver('production', ''), false);
  assert.equal(corsOriginResolver('production', null), false);
  assert.equal(corsOriginResolver('production', '   '), false);
});

test('cors: production + allowlist verilirse liste kullanilir', () => {
  assert.deepEqual(
    corsOriginResolver('production', 'https://stokya.com, https://app.stokya.com'),
    ['https://stokya.com', 'https://app.stokya.com']
  );
});

test('cors: gelistirme ortaminda tum originlere izin verilir', () => {
  assert.equal(corsOriginResolver('development', ''), true);
});

// ---------------------------------------------------------------------------
// rateLimitConfig
// ---------------------------------------------------------------------------

test('rate limit: varsayilan degerler', () => {
  const cfg = rateLimitConfig({});
  assert.equal(cfg.disabled, false);
  assert.equal(cfg.auth.max, 20);
  assert.equal(cfg.public.max, 300);
  assert.equal(cfg.global.max, 1000);
  assert.equal(cfg.auth.windowMs, 15 * 60 * 1000);
});

test('rate limit: env ile ozellestirilir', () => {
  const cfg = rateLimitConfig({
    RATE_LIMIT_DISABLED: 'true',
    AUTH_RATE_LIMIT_MAX: '3',
    PUBLIC_RATE_LIMIT_MAX: '5',
    GLOBAL_RATE_LIMIT_WINDOW_MS: '60000',
  });
  assert.equal(cfg.disabled, true);
  assert.equal(cfg.auth.max, 3);
  assert.equal(cfg.public.max, 5);
  assert.equal(cfg.global.windowMs, 60000);
});
