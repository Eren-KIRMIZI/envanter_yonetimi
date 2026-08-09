const express = require('express');
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { mapProduct } = require('../helpers');

const router = express.Router();

router.get('/', async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM products WHERE is_active = true ORDER BY name ASC'
    );
    res.json(result.rows.map(mapProduct));
  } catch (e) {
    console.error('products list error:', e);
    res.status(500).json({ error: 'Ürünler yüklenirken hata oluştu' });
  }
});

router.post('/', requireAuth, async (req, res) => {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const {
      name,
      brand = '',
      barcode = '',
      sku = '',
      description = '',
      price = 0,
      purchasePrice = 0,
      unit = 'adet',
      stock = 0,
      minStock = 5,
      imageUrls = [],
      category = 'Genel',
      metadata = null,
    } = req.body || {};
    const finalSku = sku || `PRD${Date.now()}`;

    const result = await client.query(
      `INSERT INTO products (name, brand, barcode, sku, description, price, purchase_price, unit, stock, min_stock, image_urls, category, created_at, updated_at, created_by, is_active, metadata)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,now(),now(),$13,true,$14)
       RETURNING *`,
      [
        name,
        brand,
        barcode,
        finalSku,
        description,
        price,
        purchasePrice,
        unit,
        stock,
        minStock,
        JSON.stringify(imageUrls),
        category,
        req.user.id,
        metadata ? JSON.stringify(metadata) : null,
      ]
    );
    const p = result.rows[0];

    await client.query(
      `INSERT INTO inventory (product_id, current_stock, minimum_stock, maximum_stock, location, last_updated, last_updated_by, movements)
       VALUES ($1,$2,$3,$4,'Ana Depo',now(),$5,'[]')`,
      [p.id, stock, minStock, stock * 10, req.user.id]
    );

    await client.query('COMMIT');
    res.status(201).json(mapProduct(p));
  } catch (e) {
    await client.query('ROLLBACK');
    console.error('product create error:', e);
    res.status(500).json({ error: 'Ürün eklenirken hata oluştu' });
  } finally {
    client.release();
  }
});

router.put('/:id', requireAuth, async (req, res) => {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const id = Number(req.params.id);
    const {
      name,
      brand,
      barcode,
      sku,
      description,
      price,
      purchasePrice,
      unit,
      stock,
      minStock,
      imageUrls,
      category,
      metadata,
    } = req.body || {};

    const existing = await client.query(
      'SELECT * FROM products WHERE id=$1 AND is_active=true',
      [id]
    );
    if (existing.rowCount === 0) {
      await client.query('ROLLBACK');
      return res.status(404).json({ error: 'Ürün bulunamadı' });
    }
    const cur = existing.rows[0];

    const result = await client.query(
      `UPDATE products SET
         name=$1, brand=$2, barcode=$3, sku=$4, description=$5, price=$6,
         purchase_price=COALESCE($7, purchase_price), unit=$8,
         stock=$9, min_stock=$10, image_urls=$11, category=$12, metadata=$13, updated_at=now()
       WHERE id=$14 AND is_active=true
       RETURNING *`,
      [
        name !== undefined ? name : cur.name,
        brand !== undefined ? brand : cur.brand,
        barcode !== undefined ? barcode : cur.barcode,
        sku !== undefined ? sku : cur.sku,
        description !== undefined ? description : cur.description,
        price !== undefined ? price : cur.price,
        purchasePrice !== undefined ? purchasePrice : null,
        unit !== undefined ? unit : cur.unit,
        stock !== undefined ? stock : cur.stock,
        minStock !== undefined ? minStock : cur.min_stock,
        JSON.stringify(imageUrls !== undefined ? imageUrls : cur.image_urls || []),
        category !== undefined ? category : cur.category,
        metadata !== undefined
          ? metadata
            ? JSON.stringify(metadata)
            : null
          : cur.metadata
            ? JSON.stringify(cur.metadata)
            : null,
        id,
      ]
    );

    // Stok değiştiyse inventory tablosunu ve hareketleri senkronize et
    const newStock = Number(result.rows[0].stock || 0);
    const oldStock = Number(cur.stock || 0);
    if (newStock !== oldStock) {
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
              type: 'stock_update',
              quantity: newStock - oldStock,
              reason: 'Ürün düzenleme',
            },
          ]),
          id,
        ]
      );
    }

    await client.query('COMMIT');
    res.json(mapProduct(result.rows[0]));
  } catch (e) {
    await client.query('ROLLBACK');
    console.error('product update error:', e);
    res.status(500).json({ error: 'Ürün güncellenirken hata oluştu' });
  } finally {
    client.release();
  }
});

router.delete('/:id', requireAuth, async (req, res) => {
  try {
    await pool.query(
      'UPDATE products SET is_active=false, updated_at=now() WHERE id=$1',
      [Number(req.params.id)]
    );
    res.json({ success: true });
  } catch (e) {
    console.error('product delete error:', e);
    res.status(500).json({ error: 'Ürün silinirken hata oluştu' });
  }
});

router.post('/:id/stock', requireAuth, async (req, res) => {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const id = Number(req.params.id);
    const { stock, reason } = req.body || {};

    const prod = await client.query(
      'SELECT id, stock FROM products WHERE id=$1 AND is_active=true',
      [id]
    );
    if (prod.rowCount === 0) {
      await client.query('ROLLBACK');
      return res.status(404).json({ error: 'Ürün bulunamadı' });
    }

    const newStock = Number(stock || 0);
    const oldStock = Number(prod.rows[0].stock || 0);
    const delta = newStock - oldStock;

    await client.query(
      'UPDATE products SET stock=$1, updated_at=now() WHERE id=$2',
      [newStock, id]
    );

    if (delta !== 0) {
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
              type: 'manual_update',
              quantity: delta,
              reason: reason || '',
            },
          ]),
          id,
        ]
      );
    }

    await client.query('COMMIT');
    const updated = await pool.query('SELECT * FROM products WHERE id=$1', [id]);
    res.json(mapProduct(updated.rows[0]));
  } catch (e) {
    await client.query('ROLLBACK');
    console.error('stock update error:', e);
    res.status(500).json({ error: 'Stok güncellenirken hata oluştu' });
  } finally {
    client.release();
  }
});

// Stok hareketleri (inventory.movements JSONB)
router.get('/:id/movements', async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT movements FROM inventory WHERE product_id=$1',
      [Number(req.params.id)]
    );
    if (result.rowCount === 0) return res.json([]);
    const movements = result.rows[0].movements || [];
    res.json(movements.reverse());
  } catch (e) {
    console.error('movements error:', e);
    res.status(500).json({ error: 'Stok hareketleri yüklenirken hata oluştu' });
  }
});

module.exports = router;
