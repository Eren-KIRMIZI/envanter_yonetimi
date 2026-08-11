const test = require('node:test');
const assert = require('node:assert/strict');

const { MetricsStore } = require('../../src/monitoring');

test('snapshot: bos pencere sifir deger doner', () => {
  const s = new MetricsStore(1000);
  const snap = s.snapshot();
  assert.equal(snap.total, 0);
  assert.equal(snap.avgMs, 0);
  assert.equal(snap.p95, 0);
  assert.equal(snap.errorRate5xx, 0);
});

test('snapshot: ortalama ve yuzdelikler dogru hesaplanir', () => {
  const s = new MetricsStore(1000);
  for (let i = 1; i <= 100; i++) s.record(200, i * 10); // 10..1000ms
  const snap = s.snapshot();
  assert.equal(snap.total, 100);
  assert.equal(snap.avgMs, 505);
  assert.equal(snap.p95, 950, 'p95 = 95. eleman (950ms)');
  assert.equal(snap.p99, 990, 'p99 = 99. eleman (990ms)');
  assert.equal(snap.error4xx, 0);
  assert.equal(snap.error5xx, 0);
});

test('snapshot: hata oranlari dogru sayilir', () => {
  const s = new MetricsStore(1000);
  for (let i = 0; i < 8; i++) s.record(200, 5);
  s.record(404, 5);
  s.record(500, 5);
  const snap = s.snapshot();
  assert.equal(snap.total, 10);
  assert.equal(snap.error4xx, 1);
  assert.equal(snap.error5xx, 1);
  assert.equal(snap.errorRate4xx, 0.1);
  assert.equal(snap.errorRate5xx, 0.1);
});

test('record: pencere disinda kalan eski ornekler atilir', async () => {
  const s = new MetricsStore(50);
  s.record(200, 1);
  await new Promise((r) => setTimeout(r, 80));
  s.record(200, 2);
  const snap = s.snapshot();
  assert.equal(snap.total, 1, 'sadece penceredeki son ornek kalmali');
});
