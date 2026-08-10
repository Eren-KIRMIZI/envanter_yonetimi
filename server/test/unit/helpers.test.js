// Unit: helpers.js — API yanitlarini dizeleyen map'leyiciler.
// Saf fonksiyonlardir; DB/ag gerektirmez.

const test = require('node:test');
const assert = require('node:assert/strict');

const { iso, mapUser, mapProduct, mapSale, mapCredit, mapNote, mapAppointment } =
  require('../../src/helpers');

test('iso: Date -> ISO string, null -> null', () => {
  assert.equal(iso(null), null);
  assert.equal(iso(undefined), null);
  assert.equal(iso(new Date('2026-01-02T03:04:05Z')), '2026-01-02T03:04:05.000Z');
  assert.equal(iso('2026-01-02T03:04:05Z'), '2026-01-02T03:04:05Z');
});

test('mapUser alanlari dogru doner', () => {
  const row = {
    id: 7,
    email: 'a@b.com',
    name: 'Ali',
    role: 'admin',
    business_name: 'Ali Market',
    phone: '0555',
    created_at: new Date('2026-01-01T00:00:00Z'),
    last_login_at: new Date('2026-01-02T00:00:00Z'),
    is_active: true,
  };
  const u = mapUser(row);
  assert.equal(u.id, '7');
  assert.equal(u.email, 'a@b.com');
  assert.equal(u.role, 'admin');
  assert.equal(u.businessName, 'Ali Market');
  assert.equal(u.phone, '0555');
  assert.equal(u.createdAt, '2026-01-01T00:00:00.000Z');
  assert.equal(u.lastLoginAt, '2026-01-02T00:00:00.000Z');
  assert.equal(u.isActive, true);
});

test('mapUser null alanlar null olarak korunur', () => {
  const u = mapUser({ id: 1, business_name: null, phone: null, last_login_at: null });
  assert.equal(u.businessName, null);
  assert.equal(u.phone, null);
  assert.equal(u.lastLoginAt, null);
});

test('mapProduct alanlari ve varsayilanlari dogru', () => {
  const row = {
    id: 3,
    name: 'Civata',
    brand: 'B',
    barcode: '123',
    sku: 'SKU1',
    description: '',
    price: 5,
    purchase_price: 2,
    unit: 'adet',
    stock: 40,
    min_stock: 5,
    image_urls: ['a.jpg'],
    category: 'Nalburiye',
    created_at: new Date('2026-01-01T00:00:00Z'),
    updated_at: new Date('2026-01-02T00:00:00Z'),
    created_by: 9,
    is_active: true,
    metadata: null,
  };
  const p = mapProduct(row);
  assert.equal(p.id, '3');
  assert.equal(p.name, 'Civata');
  assert.equal(p.purchasePrice, 2);
  assert.equal(p.stock, 40);
  assert.deepEqual(p.imageUrls, ['a.jpg']);
  assert.equal(p.createdBy, '9');
});

test('mapProduct image_urls bos ise [] doner', () => {
  const p = mapProduct({ id: 1, image_urls: null });
  assert.deepEqual(p.imageUrls, []);
});

test('mapSale kredi/id alanlarini dogru dizelemeler', () => {
  const withCredit = mapSale({
    id: 11,
    product_id: 3,
    product_name: 'Civata',
    quantity: 5,
    unit_price: 10,
    total_price: 50,
    sale_date: new Date('2026-01-01T00:00:00Z'),
    created_by: 9,
    credit_id: 21,
    sale_type: 'credit',
    purchase_price: 4,
    status: 'completed',
  });
  assert.equal(withCredit.id, '11');
  assert.equal(withCredit.productId, '3');
  assert.equal(withCredit.creditId, '21');
  assert.equal(withCredit.saleType, 'credit');
  assert.equal(withCredit.purchasePrice, 4);
  assert.equal(withCredit.status, 'completed');

  const plain = mapSale({ id: 1, product_id: null, credit_id: null, status: null, refund_reason: null });
  assert.equal(plain.productId, '');
  assert.equal(plain.creditId, null);
  assert.equal(plain.status, 'completed');
  assert.equal(plain.refundReason, null);
});

test('mapCredit kalan borç ve payments alanlari', () => {
  const c = mapCredit({
    id: 21,
    customer_name: 'Ali',
    customer_surname: 'Veli',
    customer_phone: '0555',
    items: [{ productId: 3, quantity: 5 }],
    total_amount: 100,
    paid_amount: 40,
    remaining_amount: 60,
    created_at: new Date('2026-01-01T00:00:00Z'),
    due_date: null,
    status: 'active',
    notes: '',
    created_by: 9,
    payments: [{ amount: 40 }],
  });
  assert.equal(c.id, '21');
  assert.equal(c.totalAmount, 100);
  assert.equal(c.paidAmount, 40);
  assert.equal(c.remainingAmount, 60);
  assert.deepEqual(c.items, [{ productId: 3, quantity: 5 }]);
  assert.deepEqual(c.payments, [{ amount: 40 }]);
});

test('mapCredit boş items/payments [] olur', () => {
  const c = mapCredit({ id: 1, items: null, payments: null });
  assert.deepEqual(c.items, []);
  assert.deepEqual(c.payments, []);
});

test('mapNote colorValue varsayilani', () => {
  const n = mapNote({ id: 1, color_value: null });
  assert.equal(n.colorValue, 4280391667);
});

test('mapAppointment businessId string olur', () => {
  const a = mapAppointment({
    id: 5,
    business_id: 9,
    customer_name: 'M',
    customer_phone: '0555',
    status: 'pending',
  });
  assert.equal(a.businessId, '9');
  assert.equal(a.status, 'pending');
});
