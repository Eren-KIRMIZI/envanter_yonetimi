// Unit: errors.js — merkezi hata formatlama.

const test = require('node:test');
const assert = require('node:assert/strict');

const { ApiError, error, notFound, errorHandler, DEFAULT_CODES } = require('../../src/utils/errors');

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

test('error: kod verilmezse status ten turetilir', () => {
  const res = makeRes();
  error(res, 404, 'Bulunamadı');
  assert.equal(res.statusCode, 404);
  assert.deepEqual(res.body, { error: { code: 'not_found', message: 'Bulunamadı' } });
});

test('error: acik kod ile dondurulur', () => {
  const res = makeRes();
  error(res, 400, 'Email zaten var', 'email_exists');
  assert.equal(res.statusCode, 400);
  assert.equal(res.body.error.code, 'email_exists');
  assert.equal(res.body.error.message, 'Email zaten var');
});

test('error: fieldErrors eklendiginde iletilir', () => {
  const res = makeRes();
  error(res, 400, 'Dogrulama hatasi', 'validation_error', { email: 'gerekli' });
  assert.deepEqual(res.body.error.fieldErrors, { email: 'gerekli' });
});

test('DEFAULT_CODES bilinmeyen status icin bad_request', () => {
  const res = makeRes();
  error(res, 418, 'garip');
  assert.equal(res.body.error.code, 'bad_request');
});

test('ApiError varsayilan kodu status icin set eder', () => {
  const e = new ApiError(403, 'Yasak');
  assert.equal(e.status, 403);
  assert.equal(e.code, 'forbidden');
  assert.equal(e.fieldErrors, undefined);
});

test('notFound 404 not_found dondurur', () => {
  const res = makeRes();
  notFound({}, res);
  assert.equal(res.statusCode, 404);
  assert.equal(res.body.error.code, 'not_found');
});

test('errorHandler ApiError i duzgun formatlar', () => {
  const res = makeRes();
  errorHandler(new ApiError(409, 'Cakisma', 'conflict', { a: 1 }), {}, res, () => {});
  assert.equal(res.statusCode, 409);
  assert.equal(res.body.error.code, 'conflict');
  assert.deepEqual(res.body.error.fieldErrors, { a: 1 });
});

test('errorHandler bilinmeyen hata 500 internal_error dondurur', () => {
  const res = makeRes();
  const original = console.error;
  console.error = () => {}; // kasten gurultu
  try {
    errorHandler(new Error('patladi'), {}, res, () => {});
  } finally {
    console.error = original;
  }
  assert.equal(res.statusCode, 500);
  assert.equal(res.body.error.code, 'internal_error');
  assert.equal(res.body.error.message, 'patladi');
});
