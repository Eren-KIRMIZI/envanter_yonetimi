const express = require('express');
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { idParamValidator, validateSale } = require('../middleware/validate');
const { mapSale } = require('../helpers');
const { error } = require('../utils/errors');
const logger = require('../utils/logger');
const cache = require('../cache');
const { parsePagination, paginated } = require('../pagination');

const router = express.Router();

// :id tasiyan tum rotalarda id dogrulamasi (gecersiz id -> 404, sorguya girmeden)
router.param('id', idParamValidator());

// Tüm satışlar (en yeni önce) — kullanıcıya özel
router.get('/', requireAuth, async (req, res) => {
  try {
    const { paging, limit, page, offset } = parsePagination(req.query);
    const where = 'WHERE created_by = $1';
    const args = [req.user.businessId];

    if (paging) {
      const [rows, count] = await Promise.all([
        pool.query(
          `SELECT * FROM sales ${where} ORDER BY sale_date DESC, id DESC LIMIT $2 OFFSET $3`,
          [req.user.businessId, limit, offset]
        ),
        pool.query(`SELECT COUNT(*)::int AS total FROM sales ${where}`, args),
      ]);
      return res.json(paginated(rows.rows.map(mapSale), count.rows[0].total, page, limit));
    }

    const result = await pool.query(
      `SELECT * FROM sales ${where} ORDER BY sale_date DESC, id DESC`,
      args
    );
    res.json(result.rows.map(mapSale));
  } catch (e) {
    logger.error('sales list error:', e);
    return error(res, 500, 'Satışlar yüklenirken hata oluştu');
  }
});

// Son N satış
router.get('/recent', requireAuth, async (req, res) => {
  try {
    const limit = Math.min(Number(req.query.limit) || 50, 500);
    const result = await pool.query(
      'SELECT * FROM sales WHERE created_by=$2 ORDER BY sale_date DESC, id DESC LIMIT $1',
      [limit, req.user.businessId]
    );
    res.json(result.rows.map(mapSale));
  } catch (e) {
    logger.error('recent sales error:', e);
    return error(res, 500, 'Satışlar yüklenirken hata oluştu');
  }
});

// Bugünkü satışlar (iade edilenler hariç)
router.get('/today', requireAuth, async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT * FROM sales
       WHERE sale_date >= date_trunc('day', now())
         AND status != 'refunded'
         AND created_by = $1
       ORDER BY sale_date DESC, id DESC`,
      [req.user.businessId]
    );
    res.json(result.rows.map(mapSale));
  } catch (e) {
    logger.error('today sales error:', e);
    return error(res, 500, 'Bugünkü satışlar yüklenirken hata oluştu');
  }
});

// Son N günün günlük satış toplamları (dashboard grafiği için)
router.get('/daily', requireAuth, async (req, res) => {
  try {
    const days = Math.min(Number(req.query.days) || 7, 90);
    const result = await pool.query(
      `SELECT to_char(sale_date AT TIME ZONE 'UTC', 'YYYY-MM-DD') AS day,
              COALESCE(SUM(total_price), 0) AS total,
              COALESCE(SUM((unit_price - COALESCE(purchase_price, 0)) * quantity), 0) AS profit,
              COUNT(*) AS count
       FROM sales
       WHERE sale_date >= date_trunc('day', now()) - ($1 || ' days')::interval
         AND status != 'refunded'
         AND created_by = $2
       GROUP BY day
       ORDER BY day ASC`,
      [days - 1, req.user.businessId]
    );
    res.json(result.rows);
  } catch (e) {
    logger.error('daily sales error:', e);
    return error(res, 500, 'Günlük satışlar yüklenirken hata oluştu');
  }
});

// En çok satan ürünler (satış adedine göre)
router.get('/top', requireAuth, async (req, res) => {
  try {
    const days = Number(req.query.days) || 30;
    const limit = Math.min(Number(req.query.limit) || 10, 50);
    const result = await pool.query(
      `SELECT product_id,
              product_name,
              SUM(quantity)::float AS quantity,
              SUM(total_price)::float AS total,
              SUM((unit_price - COALESCE(purchase_price, 0)) * quantity)::float AS profit,
              COUNT(*)::int AS count
       FROM sales
       WHERE product_id IS NOT NULL
         AND sale_date >= date_trunc('day', now()) - ($1 || ' days')::interval
         AND status != 'refunded'
         AND created_by = $3
       GROUP BY product_id, product_name
       ORDER BY quantity DESC
       LIMIT $2`,
      [days - 1, limit, req.user.businessId]
    );
    res.json(result.rows);
  } catch (e) {
    logger.error('top sales error:', e);
    return error(res, 500, 'En çok satan ürünler yüklenirken hata oluştu');
  }
});

// Ürüne göre satışlar
router.get('/product/:productId', requireAuth, async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM sales WHERE product_id=$1 AND created_by=$2 ORDER BY sale_date DESC, id DESC',
      [Number(req.params.productId), req.user.businessId]
    );
    res.json(result.rows.map(mapSale));
  } catch (e) {
    logger.error('sales by product error:', e);
    return error(res, 500, 'Satışlar yüklenirken hata oluştu');
  }
});

// Ürün satış istatistikleri
router.get('/product/:productId/stats', requireAuth, async (req, res) => {
  try {
    const pid = Number(req.params.productId);
    const today = new Date();
    const weekAgo = new Date(today.getTime() - 7 * 24 * 60 * 60 * 1000);
    const monthAgo = new Date(today.getFullYear(), today.getMonth() - 1, today.getDate());
    const yearAgo = new Date(today.getFullYear() - 1, today.getMonth(), today.getDate());

    const summarize = (rows) => {
      let quantity = 0;
      let amount = 0;
      let profit = 0;
      for (const r of rows) {
        quantity += r.quantity;
        amount += r.total_price;
        profit += (r.unit_price - (r.purchase_price || 0)) * r.quantity;
      }
      return { count: rows.length, quantity, amount, profit };
    };

    const [weekly, monthly, yearly] = await Promise.all([
      pool.query(
        'SELECT quantity, total_price, unit_price, purchase_price FROM sales WHERE product_id=$1 AND sale_date >= $2 AND status != $3 AND created_by = $4',
        [pid, weekAgo, 'refunded', req.user.businessId]
      ),
      pool.query(
        'SELECT quantity, total_price, unit_price, purchase_price FROM sales WHERE product_id=$1 AND sale_date >= $2 AND status != $3 AND created_by = $4',
        [pid, monthAgo, 'refunded', req.user.businessId]
      ),
      pool.query(
        'SELECT quantity, total_price, unit_price, purchase_price FROM sales WHERE product_id=$1 AND sale_date >= $2 AND status != $3 AND created_by = $4',
        [pid, yearAgo, 'refunded', req.user.businessId]
      ),
    ]);

    res.json({
      weekly: summarize(weekly.rows),
      monthly: summarize(monthly.rows),
      yearly: summarize(yearly.rows),
    });
  } catch (e) {
    logger.error('sales stats error:', e);
    return error(res, 500, 'Satış istatistikleri yüklenirken hata oluştu');
  }
});

// Satış ekle (stok düşürme ve hareket kaydı aynı transaction içinde, atomik).
// clientOpId verilirse idempotenttir: aynı işlem iki kez gönderilirse ikinci
// istek mevcut satışı döner, stok ikinci kez düşmez.
router.post('/', requireAuth, validateSale, async (req, res) => {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const {
      productId,
      productName,
      quantity,
      unitPrice,
      creditId = null,
      saleType = 'cash',
      clientOpId,
    } = req.body || {};

    const qty = Number(quantity);
    const uPrice = Number(unitPrice);
    if (!Number.isFinite(qty) || qty <= 0) {
      await client.query('ROLLBACK');
      return error(res, 400, 'Miktar pozitif bir sayı olmalı', 'validation_error');
    }
    if (!Number.isFinite(uPrice) || uPrice < 0) {
      await client.query('ROLLBACK');
      return error(res, 400, 'Birim fiyat negatif olamaz', 'validation_error');
    }
    let pid = null;
    if (productId != null && productId !== '') {
      pid = Number(productId);
      if (!Number.isFinite(pid)) {
        await client.query('ROLLBACK');
        return error(res, 400, 'Geçersiz ürün kimliği', 'validation_error');
      }
    }

    const opId = clientOpId ? String(clientOpId).trim().slice(0, 200) : null;

    // Idempotency: aynı işletmenin aynı clientOpId'si zaten işlenmişse mevcut
    // satışı dön (stok zaten düşmüştür).
    if (opId) {
      const existing = await client.query(
        'SELECT * FROM sales WHERE created_by=$1 AND client_op_id=$2',
        [req.user.businessId, opId]
      );
      if (existing.rowCount > 0) {
        await client.query('COMMIT');
        res.set('Idempotent-Replay', 'true');
        return res.status(200).json(mapSale(existing.rows[0]));
      }
    }

    const totalPrice = qty * uPrice;
    let finalProductId = null;
    let purchasePrice = 0;

    if (pid) {
      const prod = await client.query(
        'SELECT id, stock, purchase_price FROM products WHERE id=$1 AND is_active=true AND created_by=$2 FOR UPDATE',
        [pid, req.user.businessId]
      );
      if (prod.rowCount === 0) {
        await client.query('ROLLBACK');
        return error(res, 404, 'Ürün bulunamadı', 'product_not_found');
      }
      finalProductId = prod.rows[0].id;
      purchasePrice = Number(prod.rows[0].purchase_price || 0);
      const currentStock = Number(prod.rows[0].stock || 0);
      if (qty > currentStock) {
        await client.query('ROLLBACK');
        return error(res, 400, 'Stok yetersiz', 'insufficient_stock');
      }
      const newStock = currentStock - qty;
      await client.query(
        'UPDATE products SET stock=$1, updated_at=now() WHERE id=$2',
        [newStock, finalProductId]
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
          finalProductId,
          newStock,
          newStock * 10,
          req.user.id,
          JSON.stringify([
            {
              date: new Date().toISOString(),
              type: 'sale',
              quantity: -qty,
              reason: productName || '',
            },
          ]),
        ]
      );
    }

    // Veresiye referansı verilmişse sahiplik kontrolü (başka işletmenin veresiyesine satış bağlanamaz)
    if (creditId) {
      const cred = await client.query(
        'SELECT id FROM credits WHERE id=$1 AND created_by=$2',
        [Number(creditId), req.user.businessId]
      );
      if (cred.rowCount === 0) {
        await client.query('ROLLBACK');
        return error(res, 404, 'Veresiye kaydı bulunamadı', 'credit_not_found');
      }
    }

    let result;
    try {
      result = await client.query(
        `INSERT INTO sales (product_id, product_name, quantity, unit_price, total_price, purchase_price, sale_date, created_by, credit_id, sale_type, client_op_id)
         VALUES ($1,$2,$3,$4,$5,$9,now(),$6,$7,$8,$10)
         RETURNING *`,
        [
          finalProductId,
          productName,
          qty,
          uPrice,
          totalPrice,
          req.user.businessId,
          creditId ? Number(creditId) : null,
          saleType,
          purchasePrice,
          opId,
        ]
      );
    } catch (insertErr) {
      // Eşzamanlı idempotent tekrar: unique çakışması. Tüm transaction geri
      // alınır (stok değişikliği dahil), mevcut kayıt döndürülür.
      if (insertErr.code === '23505' && opId) {
        await client.query('ROLLBACK');
        const existing = await pool.query(
          'SELECT * FROM sales WHERE created_by=$1 AND client_op_id=$2',
          [req.user.businessId, opId]
        );
        if (existing.rowCount > 0) {
          res.set('Idempotent-Replay', 'true');
          return res.status(200).json(mapSale(existing.rows[0]));
        }
      }
      throw insertErr;
    }

    await client.query('COMMIT');
    await cache.invalidateBusiness(req.user.businessId);
    res.status(201).json(mapSale(result.rows[0]));
  } catch (e) {
    try {
      await client.query('ROLLBACK');
    } catch (_) {}
    logger.error('sale create error:', e);
    return error(res, 500, 'Satış eklenirken hata oluştu');
  } finally {
    client.release();
  }
});

// Satış iptali / iade (stok atomik geri yüklenir, kayıt işaretlenir)
router.post('/:id/refund', requireAuth, async (req, res) => {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const id = Number(req.params.id);
    const reason = (req.body || {}).reason || 'Satış iptali';

    const sale = await client.query(
      'SELECT * FROM sales WHERE id=$1 AND created_by=$2',
      [id, req.user.businessId]
    );
    if (sale.rowCount === 0) {
      await client.query('ROLLBACK');
      return error(res, 404, 'Satış bulunamadı');
    }
    const s = sale.rows[0];

    if (s.status === 'refunded') {
      await client.query('ROLLBACK');
      return error(res, 400, 'Bu satış zaten iade edilmiş', 'already_refunded');
    }
    if (s.credit_id) {
      await client.query('ROLLBACK');
      return error(res, 400, 'Veresiye satışları iade edilemez', 'credit_refund_not_allowed');
    }
    if (!s.product_id) {
      await client.query('ROLLBACK');
      return error(res, 400, 'Ürünü olmayan satış iade edilemez', 'productless_refund_not_allowed');
    }

    // Stoku geri yükle (satış hangi stok seviyesinden yapıldıysa oraya).
    // Ürün soft-delete edilmiş olsa bile iade stoku geri yükler (atomik tutarlılık).
    const qty = Number(s.quantity || 0);
    const prod = await client.query(
      'SELECT id, stock FROM products WHERE id=$1',
      [s.product_id]
    );
    if (prod.rowCount > 0) {
      const newStock = Number(prod.rows[0].stock || 0) + qty;
      await client.query(
        'UPDATE products SET stock=$1, updated_at=now() WHERE id=$2',
        [newStock, s.product_id]
      );
      await client.query(
        `UPDATE inventory SET current_stock=$1, last_updated=now(), last_updated_by=$2,
         movements = movements || $3::jsonb
         WHERE product_id=$4`,
        [
          newStock,
          req.user.id,
          JSON.stringify([
            {
              date: new Date().toISOString(),
              type: 'refund',
              quantity: qty,
              reason,
            },
          ]),
          s.product_id,
        ]
      );
    }

    await client.query(
      `UPDATE sales SET status='refunded', refunded_at=now(), refund_reason=$1 WHERE id=$2`,
      [reason, id]
    );

    await client.query('COMMIT');
    await cache.invalidateBusiness(req.user.businessId);
    const updated = await pool.query('SELECT * FROM sales WHERE id=$1', [id]);
    res.json(mapSale(updated.rows[0]));
  } catch (e) {
    await client.query('ROLLBACK');
    logger.error('sale refund error:', e);
    return error(res, 500, 'Satış iade edilirken hata oluştu');
  } finally {
    client.release();
  }
});

module.exports = router;
