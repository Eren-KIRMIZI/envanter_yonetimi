const test = require('node:test');
const assert = require('node:assert/strict');

const { validId } = require('../../src/middleware/validate');

test('validId: gecerli pozitif tam sayilari kabul eder', () => {
  assert.equal(validId('1'), 1);
  assert.equal(validId('42'), 42);
  assert.equal(validId(7), 7);
  assert.equal(validId('999999999'), 999999999);
  assert.equal(validId('0007'), 7);
});

test('validId: metin, NaN, ondalik, sifir ve negatif degerleri reddeder', () => {
  assert.equal(validId('abc'), null);
  assert.equal(validId('1; DROP TABLE'), null);
  assert.equal(validId("' OR '1'='1"), null);
  assert.equal(validId('NaN'), null);
  assert.equal(validId('1.5'), null);
  assert.equal(validId('0'), null);
  assert.equal(validId('-5'), null);
  assert.equal(validId(''), null);
  assert.equal(validId(null), null);
  assert.equal(validId(undefined), null);
});

test('validId: guvenli olmayan asiri buyuk sayilari reddeder', () => {
  assert.equal(validId('999999999999999999999999'), null);
  assert.equal(validId('1e21'), null);
});
