const test = require('node:test');
const assert = require('node:assert/strict');

const logger = require('../../src/utils/logger');

test('redact: hassas anahtarlar maskelenir', () => {
  const out = logger.redact({
    email: 'kullanici@test.local',
    password: 'gizliSifre',
    token: 'abc.def.ghi',
    authorization: 'Bearer abc.def',
    nested: { password_hash: 'x', apiKey: 'y', normal: 42 },
  });
  assert.equal(out.email, 'kullanici@test.local');
  assert.equal(out.password, '[REDACTED]');
  assert.equal(out.token, '[REDACTED]');
  assert.equal(out.authorization, '[REDACTED]');
  assert.equal(out.nested.password_hash, '[REDACTED]');
  assert.equal(out.nested.apiKey, '[REDACTED]');
  assert.equal(out.nested.normal, 42);
});

test('redact: dizi icindeki hassas degerler de temizlenir', () => {
  const out = logger.redact([{ password: 'x' }, 'metin', 7]);
  assert.deepEqual(out, [{ password: '[REDACTED]' }, 'metin', 7]);
});

test('redact: uzun degerler kirpilir', () => {
  const out = logger.redact('a'.repeat(2000));
  assert.ok(out.length < 600, 'uzun deger kisaltilmali');
  assert.match(out, /kisaltildi/);
});

test('redact: primitive degerler aynen gecer', () => {
  assert.equal(logger.redact('selam'), 'selam');
  assert.equal(logger.redact(42), 42);
  assert.equal(logger.redact(null), null);
  assert.equal(logger.redact(true), true);
});

test('redactError: hata mesajindaki Bearer token temizlenir, kod/status korunur', () => {
  const err = new Error('Yetkisiz: Bearer eyJhbGciOiJIUzI1NiJ9.firma.son');
  err.status = 401;
  err.code = 'invalid_token';
  const out = logger.redactError(err);
  assert.equal(out.name, 'Error');
  assert.ok(!out.message.includes('eyJhbGci'), 'token maskelenmeli');
  assert.match(out.message, /\[REDACTED\]/);
  assert.equal(out.status, 401);
  assert.equal(out.code, 'invalid_token');
});

test('redactError: password= degeri yansitan mesajlar temizlenir', () => {
  const out = logger.redactError(new Error('Hata: password=supersecret'));
  assert.ok(!out.message.includes('supersecret'));
});

test('requestLine: yalnizca method/yol/durum/sure icerir (query yok)', () => {
  const line = logger.requestLine(
    { method: 'GET', baseUrl: '/api', path: '/products' },
    { statusCode: 200 },
    12.34
  );
  assert.equal(line, 'GET /api/products -> 200 12.3ms');
});
