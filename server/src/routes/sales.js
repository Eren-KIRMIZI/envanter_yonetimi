const express = require('express');
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { mapSale } = require('../helpers');

const router = express.Router();

// Tüm satışlar (en yeni önce)
router.get('/', requireAuth, async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM sales ORDER BY sale_date DESC, id DESC'
    );
    res.json(result.rows.map(mapSale));
  } catch (e) {
    console.error('sales list error:', e);
    res.status(500).json({ error: 'Satışlar yüklenirken hata oluştu' });
  }
});

// Son N satış
router.get('/recent', requireAuth, async (req, res) => {
  try {
    const limit = Math.min(Number(req.query.limit) || 50, 500);
    const result = await pool.query(
      'SELECT * FROM sales ORDER BY sale_date DESC, id DESC LIMIT $1',
      [limit]
    );
    res.json(result.rows.map(mapSale));
  } catch (e) {
    console.error('recent sales error:', e);
    res.status(500).json({ error: 'Satışlar yüklenirken hata oluştu' });
  }
});

// Bugünkü satışlar
router.get('/today', requireAuth, async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT * FROM sales
       WHERE sale_date >= date_trunc('day', now())
       ORDER BY sale_date DESC, id DESC`
    );
    res.json(result.rows.map(mapSale));
  } catch (e) {
    console.error('today sales error:', e);
    res.status(500).json({ error: 'Bugünkü satışlar yüklenirken hata oluştu' });
  }
});

// Son N günün günlük satış toplamları (dashboard grafiği için)
router.get('/daily', requireAuth, async (req, res) => {
  try {
    const days = Math.min(Number(req.query.days) || 7, 90);
    const result = await pool.query(
      `SELECT to_char(sale_date AT TIME ZONE 'UTC', 'YYYY-MM-DD') AS day,
              COALESCE(SUM(total_price), 0) AS total,
              COUNT(*) AS count
       FROM sales
       WHERE sale_date >= date_trunc('day', now()) - ($1 || ' days')::interval
       GROUP BY day
       ORDER BY day ASC`,
      [days - 1]
    );
    res.json(result.rows);
  } catch (e) {
    console.error('daily sales error:', e);
    res.status(500).json({ error: 'Günlük satışlar yüklenirken hata oluştu' });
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
              COUNT(*)::int AS count
       FROM sales
       WHERE product_id IS NOT NULL
         AND sale_date >= date_trunc('day', now()) - ($1 || ' days')::interval
       GROUP BY product_id, product_name
       ORDER BY quantity DESC
       LIMIT $2`,
      [days - 1, limit]
    );
    res.json(result.rows);
  } catch (e) {
    console.error('top sales error:', e);
    res.status(500).json({ error: 'En çok satan ürünler yüklenirken hata oluştu' });
  }
});

// Ürüne göre satışlar
router.get('/product/:productId', requireAuth, async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM sales WHERE product_id=$1 ORDER BY sale_date DESC, id DESC',
      [Number(req.params.productId)]
    );
    res.json(result.rows.map(mapSale));
  } catch (e) {
    console.error('sales by product error:', e);
    res.status(500).json({ error: 'Satışlar yüklenirken hata oluştu' });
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
      for (const r of rows) {
        quantity += r.quantity;
        amount += r.total_price;
      }
      return { count: rows.length, quantity, amount };
    };

    const [weekly, monthly, yearly] = await Promise.all([
      pool.query(
        'SELECT quantity, total_price FROM sales WHERE product_id=$1 AND sale_date >= $2',
        [pid, weekAgo]
      ),
      pool.query(
        'SELECT quantity, total_price FROM sales WHERE product_id=$1 AND sale_date >= $2',
        [pid, monthAgo]
      ),
      pool.query(
        'SELECT quantity, total_price FROM sales WHERE product_id=$1 AND sale_date >= $2',
        [pid, yearAgo]
      ),
    ]);

    res.json({
      weekly: summarize(weekly.rows),
      monthly: summarize(monthly.rows),
      yearly: summarize(yearly.rows),
    });
  } catch (e) {
    console.error('sales stats error:', e);
    res.status(500).json({ error: 'Satış istatistikleri yüklenirken hata oluştu' });
  }
});

// Satış ekle (stok düşürme ve hareket kaydı aynı transaction içinde, atomik)
router.post('/', requireAuth, async (req, res) => {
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
    } = req.body || {};

    const totalPrice = (quantity || 0) * (unitPrice || 0);
    let finalProductId = null;

    if (productId) {
      const prod = await client.query(
        'SELECT id, stock FROM products WHERE id=$1 AND is_active=true',
        [Number(productId)]
      );
      if (prod.rowCount === 0) {
        await client.query('ROLLBACK');
        return res.status(404).json({ error: 'Ürün bulunamadı' });
      }
      finalProductId = prod.rows[0].id;
      const currentStock = Number(prod.rows[0].stock || 0);
      if (quantity > currentStock) {
        await client.query('ROLLBACK');
        return res.status(400).json({ error: 'Stok yetersiz' });
      }
      const newStock = currentStock - quantity;
      await client.query(
        'UPDATE products SET stock=$1, updated_at=now() WHERE id=$2',
        [newStock, finalProductId]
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
              type: 'sale',
              quantity: -quantity,
              reason: productName || '',
            },
          ]),
          finalProductId,
        ]
      );
    }

    const result = await client.query(
      `INSERT INTO sales (product_id, product_name, quantity, unit_price, total_price, sale_date, created_by, credit_id, sale_type)
       VALUES ($1,$2,$3,$4,$5,now(),$6,$7,$8)
       RETURNING *`,
      [
        finalProductId,
        productName,
        quantity,
        unitPrice,
        totalPrice,
        req.user.id,
        creditId ? Number(creditId) : null,
        saleType,
      ]
    );

    await client.query('COMMIT');
    res.status(201).json(mapSale(result.rows[0]));
  } catch (e) {
    await client.query('ROLLBACK');
    console.error('sale create error:', e);
    res.status(500).json({ error: 'Satış eklenirken hata oluştu' });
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

    const sale = await client.query('SELECT * FROM sales WHERE id=$1', [id]);
    if (sale.rowCount === 0) {
      await client.query('ROLLBACK');
      return res.status(404).json({ error: 'Satış bulunamadı' });
    }
    const s = sale.rows[0];

    if (s.status === 'refunded') {
      await client.query('ROLLBACK');
      return res.status(400).json({ error: 'Bu satış zaten iade edilmiş' });
    }
    if (s.credit_id) {
      await client.query('ROLLBACK');
      return res.status(400).json({ error: 'Veresiye satışları iade edilemez' });
    }
    if (!s.product_id) {
      await client.query('ROLLBACK');
      return res.status(400).json({ error: 'Ürünü olmayan satış iade edilemez' });
    }

    // Stoku geri yükle (satış hangi stok seviyesinden yapıldıysa oraya)
    const qty = Number(s.quantity || 0);
    const prod = await client.query(
      'SELECT id, stock FROM products WHERE id=$1 AND is_active=true',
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
    const updated = await pool.query('SELECT * FROM sales WHERE id=$1', [id]);
    res.json(mapSale(updated.rows[0]));
  } catch (e) {
    await client.query('ROLLBACK');
    console.error('sale refund error:', e);
    res.status(500).json({ error: 'Satış iade edilirken hata oluştu' });
  } finally {
    client.release();
  }
});

module.exports = router;
