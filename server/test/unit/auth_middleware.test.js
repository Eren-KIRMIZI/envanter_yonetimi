// Unit: auth middleware — JWT imzalama ve koruma.

const test = require('node:test');
const assert = require('node:assert/strict');

const { signToken, requireAuth, JWT_SECRET } = require('../../src/middleware/auth');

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

function makeReq(headers = {}) {
  return { headers };
}

test('signToken bir JWT uretir ve imza dogrulanabilir', () => {
  const token = signToken({ id: 42, email: 'a@b.com', role: 'admin' });
  assert.equal(typeof token, 'string');
  assert.ok(token.split('.').length === 3, 'JWT uc parcadan olusmali');

  const req = makeReq({ authorization: `Bearer ${token}` });
  const res = makeRes();
  let nextCalled = false;
  requireAuth(req, res, () => {
    nextCalled = true;
  });
  assert.equal(nextCalled, true);
  assert.equal(req.user.id, 42);
  assert.equal(req.user.role, 'admin');
});

test('requireAuth: token yoksa 401 auth_required', () => {
  const req = makeReq({});
  const res = makeRes();
  let nextCalled = false;
  requireAuth(req, res, () => {
    nextCalled = true;
  });
  assert.equal(nextCalled, false);
  assert.equal(res.statusCode, 401);
  assert.equal(res.body.error.code, 'auth_required');
});

test('requireAuth: Bearer disinda format 401 auth_required', () => {
  const req = makeReq({ authorization: 'Basic abc' });
  const res = makeRes();
  requireAuth(req, res, () => {});
  assert.equal(res.statusCode, 401);
  assert.equal(res.body.error.code, 'auth_required');
});

test('requireAuth: bozuk token 401 invalid_token', () => {
  const req = makeReq({ authorization: 'Bearer sahte.token.burada' });
  const res = makeRes();
  requireAuth(req, res, () => {});
  assert.equal(res.statusCode, 401);
  assert.equal(res.body.error.code, 'invalid_token');
});

test('requireAuth: yanlis imzali token 401 invalid_token', () => {
  const other = require('jsonwebtoken');
  const token = other.sign({ id: 1 }, 'farkli-secret');
  const req = makeReq({ authorization: `Bearer ${token}` });
  const res = makeRes();
  requireAuth(req, res, () => {});
  assert.equal(res.statusCode, 401);
  assert.equal(res.body.error.code, 'invalid_token');
});

test('requireAuth: HS256 disinda algoritmayla imzali token reddedilir (alg pinning)', () => {
  const other = require('jsonwebtoken');
  const token = other.sign({ id: 1 }, JWT_SECRET, { algorithm: 'HS512' });
  const req = makeReq({ authorization: `Bearer ${token}` });
  const res = makeRes();
  requireAuth(req, res, () => {});
  assert.equal(res.statusCode, 401);
  assert.equal(res.body.error.code, 'invalid_token');
});
