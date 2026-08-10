const express = require('express');
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { mapCredit, iso } = require('../helpers');

const router = express.Router();

// Vadesi gecenleri isaretle, sonra listeyi don
async function markOverdueAndList() {
  await pool.query(
    `UPDATE credits SET status='overdue'
     WHERE status='active' AND remaining_amount > 0 AND due_date IS NOT NULL AND due_date < now()`
  );
  const result = await pool.query(
    'SELECT * FROM credits ORDER BY created_at DESC, id DESC'
  );
  return result.rows.map(mapCredit);
}

router.get('/', requireAuth, async (req, res) => {
  try {
    res.json(await markOverdueAndList());
  } catch (e) {
    console.error('credits list error:', e);
    res.status(500).json({ error: 'Veresiye kayıtları yüklenirken hata oluştu' });
  }
});

// Veresiye ekle (ürün çıkışı yapıldığı için stok düşürme + satış kaydı aynı transaction'da)
router.post('/', requireAuth, async (req, res) => {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const {
      customerName,
      customerSurname = '',
      customerPhone = '',
      items = [],
      totalAmount,
      dueDate = null,
      notes = '',
    } = req.body || {};

    if (!customerName || totalAmount == null) {
      await client.query('ROLLBACK');
      return res.status(400).json({ error: 'Müşteri adı ve tutar gerekli' });
    }

    const result = await client.query(
      `INSERT INTO credits (customer_name, customer_surname, customer_phone, items, total_amount, paid_amount, remaining_amount, created_at, due_date, status, notes, created_by, payments)
       VALUES ($1,$2,$3,$4,$5,0,$5,now(),$6,'active',$7,$8,'[]')
       RETURNING *`,
      [
        customerName,
        customerSurname,
        customerPhone,
        JSON.stringify(items || []),
        totalAmount,
        dueDate ? new Date(dueDate) : null,
        notes,
        req.user.id,
      ]
    );
    const creditId = result.rows[0].id;

    for (const item of items || []) {
      const qty = Number(item.quantity || 0);
      if (qty <= 0) continue;
      const pid = item.productId ? Number(item.productId) : null;
      if (!pid) continue;

      const prod = await client.query(
        'SELECT id, stock, name, purchase_price FROM products WHERE id=$1 AND is_active=true FOR UPDATE',
        [pid]
      );
      if (prod.rowCount === 0) continue;

      const p = prod.rows[0];
      const qtyNum = Number(qty);
      if (qtyNum > Number(p.stock || 0)) {
        await client.query('ROLLBACK');
        return res.status(400).json({ error: `Yetersiz stok: ${p.name}` });
      }
      const newStock = Number(p.stock || 0) - qtyNum;
      await client.query(
        'UPDATE products SET stock=$1, updated_at=now() WHERE id=$2',
        [newStock, pid]
      );
      await client.query(
        `INSERT INTO inventory (product_id, current_stock, minimum_stock, maximum_stock, location, last_updated, last_updated_by, movements)
         VALUES ($1,$2,(SELECT min_stock FROM products WHERE id=$1),$3,'Ana Depo',now(),$4,$5::jsonb)
         ON CONFLICT (product_id) DO UPDATE SET
           current_stock = EXCLUDED.current_stock,
           last_updated = now(),
           last_updated_by = EXCLUDED.last_updated_by,
           movements = inventory.movements || EXCLUDED.movements`,
        [
          pid,
          newStock,
          newStock * 10,
          req.user.id,
          JSON.stringify([
            {
              date: new Date().toISOString(),
              type: 'sale',
              quantity: -qtyNum,
              reason: 'Veresiye',
            },
          ]),
        ]
      );

      const unitPrice = Number(item.unitPrice || 0);
      const purchasePrice = Number(p.purchase_price || 0);
      await client.query(
        `INSERT INTO sales (product_id, product_name, quantity, unit_price, total_price, purchase_price, sale_date, created_by, credit_id, sale_type)
         VALUES ($1,$2,$3,$4,$5,$9,now(),$6,$7,'credit')
         RETURNING *`,
        [
          pid,
          item.productName || p.name,
          qtyNum,
          unitPrice,
          qtyNum * unitPrice,
          req.user.id,
          creditId,
          purchasePrice,
        ]
      );
    }

    await client.query('COMMIT');
    res.status(201).json(mapCredit(result.rows[0]));
  } catch (e) {
    await client.query('ROLLBACK');
    console.error('credit create error:', e);
    res.status(500).json({ error: 'Veresiye eklenirken hata oluştu' });
  } finally {
    client.release();
  }
});

router.put('/:id', requireAuth, async (req, res) => {
  try {
    const id = Number(req.params.id);
    const {
      customerName,
      customerSurname,
      customerPhone,
      items,
      totalAmount,
      paidAmount,
      dueDate,
      status,
      notes,
      payments,
    } = req.body || {};

    const remainingAmount = (totalAmount || 0) - (paidAmount || 0);
    let newStatus = status;
    if (remainingAmount <= 0) newStatus = 'paid';

    const result = await pool.query(
      `UPDATE credits SET
         customer_name=$1, customer_surname=$2, customer_phone=$3, items=$4,
         total_amount=$5, paid_amount=$6, remaining_amount=$7, due_date=$8,
         status=$9, notes=$10, payments=$11
       WHERE id=$12
       RETURNING *`,
      [
        customerName,
        customerSurname,
        customerPhone,
        JSON.stringify(items || []),
        totalAmount,
        paidAmount,
        remainingAmount,
        dueDate ? new Date(dueDate) : null,
        newStatus,
        notes,
        JSON.stringify(payments || []),
        id,
      ]
    );
    if (result.rowCount === 0) return res.status(404).json({ error: 'Veresiye kaydı bulunamadı' });
    res.json(mapCredit(result.rows[0]));
  } catch (e) {
    console.error('credit update error:', e);
    res.status(500).json({ error: 'Veresiye güncellenirken hata oluştu' });
  }
});

router.delete('/:id', requireAuth, async (req, res) => {
  try {
    await pool.query('DELETE FROM credits WHERE id=$1', [Number(req.params.id)]);
    res.json({ success: true });
  } catch (e) {
    console.error('credit delete error:', e);
    res.status(500).json({ error: 'Veresiye silinirken hata oluştu' });
  }
});

router.post('/:id/payments', requireAuth, async (req, res) => {
  try {
    const id = Number(req.params.id);
    const { amount, method = 'cash', notes = '' } = req.body || {};

    const credit = await pool.query('SELECT * FROM credits WHERE id=$1', [id]);
    if (credit.rowCount === 0) {
      return res.status(404).json({ error: 'Veresiye kaydı bulunamadı' });
    }
    const c = credit.rows[0];

    const payment = {
      amount,
      date: iso(new Date()),
      method,
      notes,
      receivedBy: String(req.user.id),
    };
    const payments = [...(c.payments || []), payment];
    const newPaidAmount = (c.paid_amount || 0) + amount;
    const newRemainingAmount = (c.total_amount || 0) - newPaidAmount;
    const newStatus = newRemainingAmount <= 0 ? 'paid' : c.status;

    const result = await pool.query(
      `UPDATE credits SET payments=$1, paid_amount=$2, remaining_amount=$3, status=$4
       WHERE id=$5 RETURNING *`,
      [JSON.stringify(payments), newPaidAmount, newRemainingAmount, newStatus, id]
    );
    res.json(mapCredit(result.rows[0]));
  } catch (e) {
    console.error('payment add error:', e);
    res.status(500).json({ error: 'Ödeme eklenirken hata oluştu' });
  }
});

module.exports = router;
