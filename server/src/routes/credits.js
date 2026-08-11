const express = require('express');
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { idParamValidator, validateCredit } = require('../middleware/validate');
const { mapCredit, iso } = require('../helpers');
const { error } = require('../utils/errors');
const logger = require('../utils/logger');
const cache = require('../cache');
const { parsePagination, paginated } = require('../pagination');

const router = express.Router();

// :id tasiyan tum rotalarda id dogrulamasi (gecersiz id -> 404, sorguya girmeden)
router.param('id', idParamValidator());

// Vadesi gecenleri isaretle (yalnizca bu kullanicinin kayitlari), sonra listeyi don
async function markOverdueAndList(userId, pg = {}) {
  await pool.query(
    `UPDATE credits SET status='overdue'
     WHERE status='active' AND remaining_amount > 0 AND due_date IS NOT NULL AND due_date < now()
       AND created_by=$1 AND is_active = true`,
    [userId]
  );

  const where = 'WHERE created_by = $1 AND is_active = true';
  const args = [userId];
  if (pg.paging) {
    const [rows, count] = await Promise.all([
      pool.query(
        `SELECT * FROM credits ${where} ORDER BY created_at DESC, id DESC LIMIT $2 OFFSET $3`,
        [userId, pg.limit, pg.offset]
      ),
      pool.query(`SELECT COUNT(*)::int AS total FROM credits ${where}`, args),
    ]);
    return paginated(rows.rows.map(mapCredit), count.rows[0].total, pg.page, pg.limit);
  }

  const result = await pool.query(
    `SELECT * FROM credits ${where} ORDER BY created_at DESC, id DESC`,
    args
  );
  return result.rows.map(mapCredit);
}

router.get('/', requireAuth, async (req, res) => {
  try {
    res.json(await markOverdueAndList(req.user.businessId, parsePagination(req.query)));
  } catch (e) {
    logger.error('credits list error:', e);
    return error(res, 500, 'Veresiye kayıtları yüklenirken hata oluştu');
  }
});

// Veresiye ekle (ürün çıkışı yapıldığı için stok düşürme + satış kaydı aynı transaction'da).
// clientOpId verilirse idempotenttir: tekrar gönderilirse mevcut veresiye döner.
router.post('/', requireAuth, validateCredit, async (req, res) => {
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
      clientOpId,
    } = req.body || {};

    if (!customerName || totalAmount == null) {
      await client.query('ROLLBACK');
      return error(res, 400, 'Müşteri adı ve tutar gerekli', 'validation_error');
    }
    const total = Number(totalAmount);
    if (!Number.isFinite(total) || total < 0) {
      await client.query('ROLLBACK');
      return error(res, 400, 'Geçersiz tutar', 'validation_error');
    }

    const opId = clientOpId ? String(clientOpId).trim().slice(0, 200) : null;
    if (opId) {
      const existing = await client.query(
        'SELECT * FROM credits WHERE created_by=$1 AND client_op_id=$2 AND is_active=true',
        [req.user.businessId, opId]
      );
      if (existing.rowCount > 0) {
        await client.query('COMMIT');
        res.set('Idempotent-Replay', 'true');
        return res.status(200).json(mapCredit(existing.rows[0]));
      }
    }

    let result;
    try {
      result = await client.query(
        `INSERT INTO credits (customer_name, customer_surname, customer_phone, items, total_amount, paid_amount, remaining_amount, created_at, due_date, status, notes, created_by, payments, client_op_id)
         VALUES ($1,$2,$3,$4,$5,0,$5,now(),$6,'active',$7,$8,'[]',$9)
         RETURNING *`,
        [
          customerName,
          customerSurname,
          customerPhone,
          JSON.stringify(items || []),
          total,
          dueDate ? new Date(dueDate) : null,
          notes,
          req.user.businessId,
          opId,
        ]
      );
    } catch (insertErr) {
      if (insertErr.code === '23505' && opId) {
        await client.query('ROLLBACK');
        const existing = await pool.query(
          'SELECT * FROM credits WHERE created_by=$1 AND client_op_id=$2 AND is_active=true',
          [req.user.businessId, opId]
        );
        if (existing.rowCount > 0) {
          res.set('Idempotent-Replay', 'true');
          return res.status(200).json(mapCredit(existing.rows[0]));
        }
      }
      throw insertErr;
    }
    const creditId = result.rows[0].id;

    for (const item of items || []) {
      const qty = Number(item.quantity || 0);
      if (qty <= 0) continue;
      const pid = item.productId ? Number(item.productId) : null;
      if (!pid) continue;

      const prod = await client.query(
        'SELECT id, stock, name, purchase_price FROM products WHERE id=$1 AND is_active=true AND created_by=$2 FOR UPDATE',
        [pid, req.user.businessId]
      );
      if (prod.rowCount === 0) {
        await client.query('ROLLBACK');
        return error(res, 404, 'Ürün bulunamadı', 'product_not_found');
      }

      const p = prod.rows[0];
      const qtyNum = Number(qty);
      if (qtyNum > Number(p.stock || 0)) {
        await client.query('ROLLBACK');
        return error(res, 400, `Yetersiz stok: ${p.name}`, 'insufficient_stock');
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
         VALUES ($1,$2,$3,$4,$5,$8,now(),$6,$7,'credit')
         RETURNING *`,
        [
          pid,
          item.productName || p.name,
          qtyNum,
          unitPrice,
          qtyNum * unitPrice,
          req.user.businessId,
          creditId,
          purchasePrice,
        ]
      );
    }

    await client.query('COMMIT');
    await cache.invalidateBusiness(req.user.businessId);
    res.status(201).json(mapCredit(result.rows[0]));
  } catch (e) {
    try {
      await client.query('ROLLBACK');
    } catch (_) {}
    logger.error('credit create error:', e);
    return error(res, 500, 'Veresiye eklenirken hata oluştu');
  } finally {
    client.release();
  }
});

router.put('/:id', requireAuth, validateCredit, async (req, res) => {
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
       WHERE id=$12 AND created_by=$13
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
        req.user.businessId,
      ]
    );
    if (result.rowCount === 0) return error(res, 404, 'Veresiye kaydı bulunamadı');
    await cache.invalidateBusiness(req.user.businessId);
    res.json(mapCredit(result.rows[0]));
  } catch (e) {
    logger.error('credit update error:', e);
    return error(res, 500, 'Veresiye güncellenirken hata oluştu');
  }
});

router.delete('/:id', requireAuth, async (req, res) => {
  try {
    await pool.query('UPDATE credits SET is_active=false WHERE id=$1 AND created_by=$2', [
      Number(req.params.id),
      req.user.businessId,
    ]);
    await cache.invalidateBusiness(req.user.businessId);
    res.json({ success: true });
  } catch (e) {
    logger.error('credit delete error:', e);
    return error(res, 500, 'Veresiye silinirken hata oluştu');
  }
});

// Ödeme ekle (satır kilitli tek transaction; aynı clientOpId tekrar işlenmez)
router.post('/:id/payments', requireAuth, async (req, res) => {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const id = Number(req.params.id);
    const { amount, method = 'cash', notes = '', clientOpId } = req.body || {};

    const amt = Number(amount);
    if (!Number.isFinite(amt) || amt <= 0) {
      await client.query('ROLLBACK');
      return error(res, 400, 'Ödeme tutarı pozitif bir sayı olmalı', 'validation_error');
    }

    const credit = await client.query(
      'SELECT * FROM credits WHERE id=$1 AND created_by=$2 AND is_active=true FOR UPDATE',
      [id, req.user.businessId]
    );
    if (credit.rowCount === 0) {
      await client.query('ROLLBACK');
      return error(res, 404, 'Veresiye kaydı bulunamadı');
    }
    const c = credit.rows[0];

    const opId = clientOpId ? String(clientOpId).trim().slice(0, 200) : null;
    if (opId && (c.payments || []).some((p) => p && p.clientOpId === opId)) {
      await client.query('COMMIT');
      res.set('Idempotent-Replay', 'true');
      return res.status(200).json(mapCredit(c));
    }

    const payment = {
      amount: amt,
      date: iso(new Date()),
      method,
      notes,
      receivedBy: String(req.user.id),
      clientOpId: opId,
    };
    const payments = [...(c.payments || []), payment];
    const newPaidAmount = (c.paid_amount || 0) + amt;
    const newRemainingAmount = (c.total_amount || 0) - newPaidAmount;
    const newStatus = newRemainingAmount <= 0 ? 'paid' : c.status;

    const result = await client.query(
      `UPDATE credits SET payments=$1, paid_amount=$2, remaining_amount=$3, status=$4
       WHERE id=$5 AND created_by=$6 RETURNING *`,
      [JSON.stringify(payments), newPaidAmount, newRemainingAmount, newStatus, id, req.user.businessId]
    );
    await client.query('COMMIT');
    await cache.invalidateBusiness(req.user.businessId);
    res.json(mapCredit(result.rows[0]));
  } catch (e) {
    try {
      await client.query('ROLLBACK');
    } catch (_) {}
    logger.error('payment add error:', e);
    return error(res, 500, 'Ödeme eklenirken hata oluştu');
  } finally {
    client.release();
  }
});

module.exports = router;
