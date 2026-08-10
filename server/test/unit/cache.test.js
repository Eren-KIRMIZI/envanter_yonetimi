// Unit: cache.js — fail-open davranis.
// Redis yokken cache katmani sessizce no-op olmali; kaynak veri etkilenmemeli.

process.env.CACHE_ENABLED = 'false';

const test = require('node:test');
const assert = require('node:assert/strict');

const cache = require('../../src/cache');

test('CACHE_ENABLED=false iken isReady false olur', () => {
  assert.equal(cache.isReady(), false);
});

test('getJSON Redis olmadan null doner (fail-open)', async () => {
  const val = await cache.getJSON('public:products');
  assert.equal(val, null);
});

test('setJSON no-op olur, hata firlatmaz', async () => {
  await cache.setJSON('x', { a: 1 }, 60);
  assert.equal(await cache.getJSON('x'), null);
});

test('del / flushByPrefix / invalidateBusiness no-op olur, hata firlatmaz', async () => {
  await cache.del('public:products');
  await cache.flushByPrefix('public:business:1:products');
  await cache.invalidateBusiness('1');
});
