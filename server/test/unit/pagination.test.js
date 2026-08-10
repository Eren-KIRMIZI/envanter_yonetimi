// Unit: pagination.js — sayfalama sözleşmesi.

const test = require('node:test');
const assert = require('node:assert/strict');

const { parsePagination, paginated } = require('../../src/pagination');

test('parsePagination: parametre yoksa paging=false', () => {
  assert.deepEqual(parsePagination(), { paging: false });
  assert.deepEqual(parsePagination({}), { paging: false });
  assert.deepEqual(parsePagination({ page: '', limit: '' }), { paging: false });
});

test('parsePagination: page+limit verilirse limit/page/offset hesaplar', () => {
  assert.deepEqual(parsePagination({ page: '2', limit: '10' }), {
    paging: true,
    limit: 10,
    page: 2,
    offset: 10,
  });
});

test('parsePagination: yalnizca page verilirse varsayilan limit 50', () => {
  const r = parsePagination({ page: '3' });
  assert.equal(r.paging, true);
  assert.equal(r.limit, 50);
  assert.equal(r.page, 3);
  assert.equal(r.offset, 100);
});

test('parsePagination: yalnizca limit verilirse varsayilan page 1', () => {
  const r = parsePagination({ limit: '25' });
  assert.equal(r.paging, true);
  assert.equal(r.page, 1);
  assert.equal(r.offset, 0);
});

test('parsePagination: limit ust siniri 500, alt siniri 1', () => {
  assert.equal(parsePagination({ limit: '99999' }).limit, 500);
  assert.equal(parsePagination({ limit: '-5' }).limit, 1);
  assert.equal(parsePagination({ limit: '0' }).limit, 50); // 0 -> varsayilan 50
});

test('parsePagination: page en az 1 olur', () => {
  assert.equal(parsePagination({ page: '0' }).page, 1);
  assert.equal(parsePagination({ page: '-3' }).page, 1);
});

test('paginated: hasMore dogru hesaplanir', () => {
  assert.equal(paginated([1, 2], 10, 1, 10).hasMore, false);
  assert.equal(paginated([1, 2], 11, 1, 10).hasMore, true);
  assert.equal(paginated([1, 2], 20, 2, 10).hasMore, false);
  assert.equal(paginated([1, 2], 21, 2, 10).hasMore, true);
});

test('paginated: items/total/page/limit korunur', () => {
  const r = paginated(['a', 'b'], 42, 3, 20);
  assert.deepEqual(r.items, ['a', 'b']);
  assert.equal(r.total, 42);
  assert.equal(r.page, 3);
  assert.equal(r.limit, 20);
});
