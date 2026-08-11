const express = require('express');
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { idParamValidator, validateProduct } = require('../middleware/validate');
const { mapProduct } = require('../helpers');
const { error } = require('../utils/errors');
const logger = require('../utils/logger');
const cache = require('../cache');
const { parsePagination, paginated } = require('../pagination');

const router = express.Router();

// :id tasiyan tum rotalarda id dogrulamasi (gecersiz id -> 404, sorguya girmeden)
router.param('id', idParamValidator());

// Kendi işletmesinin ürünleri (kullanıcıya özel; vitrin /api/public altındadır)
router.get('/', requireAuth, async (req, res) => {
  try {
    const { paging, limit, page, offset } = parsePagination(req.query);
    const where = 'WHERE is_active = true AND created_by = $1';
    const args = [req.user.businessId];

    if (paging) {
      const [rows, count] = await Promise.all([
        pool.query(
          `SELECT * FROM products ${where} ORDER BY name ASC LIMIT $2 OFFSET $3`,
          [req.user.businessId, limit, offset]
        ),
        pool.query(`SELECT COUNT(*)::int AS total FROM products ${where}`, args),
      ]);
      return res.json(paginated(rows.rows.map(mapProduct), count.rows[0].total, page, limit));
    }

    const result = await pool.query(
      `SELECT * FROM products ${where} ORDER BY name ASC`,
      args
    );
    res.json(result.rows.map(mapProduct));
  } catch (e) {
    logger.error('products list error:', e);
    return error(res, 500, 'Ürünler yüklenirken hata oluştu');
  }
});

// Kritik stoktaki ürünler (sunucu tarafı tek kaynak; 30 günlük satışla birlikte)
router.get('/low-stock', requireAuth, async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT p.id::text, p.name, p.brand, p.unit, p.stock, p.min_stock, p.price, p.purchase_price,
              COALESCE(s.sold_30, 0)::float AS sold_30
       FROM products p
       LEFT JOIN (
         SELECT s.product_id, SUM(s.quantity) AS sold_30
         FROM sales s
         WHERE s.sale_date >= date_trunc('day', now()) - interval '30 days'
         GROUP BY s.product_id
       ) s ON s.product_id = p.id
       WHERE p.is_active = true AND p.stock <= p.min_stock AND p.created_by = $1
       ORDER BY (p.stock::float / NULLIF(p.min_stock, 0)) ASC
       LIMIT 100`,
      [req.user.businessId]
    );
    res.json(
      result.rows.map((row) => ({
        id: row.id,
        name: row.name,
        brand: row.brand,
        unit: row.unit,
        stock: row.stock,
        minStock: row.min_stock,
        price: row.price,
        purchasePrice: row.purchase_price,
        sold30: row.sold_30,
      }))
    );
  } catch (e) {
    logger.error('low stock error:', e);
    return error(res, 500, 'Kritik stok ürünleri yüklenirken hata oluştu');
  }
});

router.post('/', requireAuth, validateProduct, async (req, res) => {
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
      category = 'Nalburiye',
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
        req.user.businessId,
        metadata ? JSON.stringify(metadata) : null,
      ]
    );
    const p = result.rows[0];

    await client.query(
      `INSERT INTO inventory (product_id, current_stock, minimum_stock, maximum_stock, location, last_updated, last_updated_by, movements)
       VALUES ($1,$2,$3,$4,'Ana Depo',now(),$5,'[]')`,
      [p.id, stock, minStock, stock * 10, req.user.id] // req.user.id stays for last_updated_by
    );

    await client.query('COMMIT');
    await cache.invalidateBusiness(req.user.businessId);
    res.status(201).json(mapProduct(p));
  } catch (e) {
    await client.query('ROLLBACK');
    logger.error('product create error:', e);
    return error(res, 500, 'Ürün eklenirken hata oluştu');
  } finally {
    client.release();
  }
});

// Toplu Ürün Yükleme (Import)
router.post('/import', requireAuth, async (req, res) => {
  const products = req.body?.products;
  if (!Array.isArray(products) || products.length === 0) {
    return error(res, 400, 'Geçerli bir ürün listesi gönderilmedi', 'validation_error');
  }
  
  if (products.length > 500) {
    return error(res, 400, 'Tek seferde en fazla 500 ürün yüklenebilir', 'limit_exceeded');
  }

  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    let importedCount = 0;
    
    for (const p of products) {
      if (!p.name) continue; // İsim zorunlu
      
      const barcode = p.barcode || '';
      const finalSku = p.sku || `PRD${Date.now()}${Math.floor(Math.random() * 1000)}`;
      const stock = Number(p.stock) || 0;
      const minStock = Number(p.minStock) || 5;
      const price = Number(p.price) || 0;
      const purchasePrice = Number(p.purchasePrice) || 0;
      
      const result = await client.query(
        `INSERT INTO products (name, brand, barcode, sku, description, price, purchase_price, unit, stock, min_stock, category, created_at, updated_at, created_by, is_active)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,now(),now(),$12,true)
         RETURNING id`,
        [
          p.name,
          p.brand || '',
          barcode,
          finalSku,
          p.description || '',
          price,
          purchasePrice,
          p.unit || 'adet',
          stock,
          minStock,
          p.category || 'Nalburiye',
          req.user.businessId,
        ]
      );
      
      const newId = result.rows[0].id;
      
      await client.query(
        `INSERT INTO inventory (product_id, current_stock, minimum_stock, maximum_stock, location, last_updated, last_updated_by, movements)
         VALUES ($1,$2,$3,$4,'Ana Depo',now(),$5,'[]')`,
        [newId, stock, minStock, stock * 10, req.user.id]
      );
      
      importedCount++;
    }
    
    await client.query('COMMIT');
    await cache.invalidateBusiness(req.user.businessId);
    res.json({ success: true, count: importedCount });
  } catch (e) {
    await client.query('ROLLBACK');
    logger.error('bulk product import error:', e);
    return error(res, 500, 'Toplu ürün yükleme sırasında hata oluştu');
  } finally {
    client.release();
  }
});

router.put('/:id', requireAuth, validateProduct, async (req, res) => {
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
      'SELECT * FROM products WHERE id=$1 AND is_active=true AND created_by=$2',
      [id, req.user.businessId]
    );
    if (existing.rowCount === 0) {
      await client.query('ROLLBACK');
      return error(res, 404, 'Ürün bulunamadı');
    }
    const cur = existing.rows[0];

    const result = await client.query(
      `UPDATE products SET
         name=$1, brand=$2, barcode=$3, sku=$4, description=$5, price=$6,
         purchase_price=COALESCE($7, purchase_price), unit=$8,
         stock=$9, min_stock=$10, image_urls=$11, category=$12, metadata=$13, updated_at=now()
       WHERE id=$14 AND is_active=true AND created_by=$15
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
        req.user.businessId,
      ]
    );

    // Stok/min_stok değiştiyse inventory tablosunu ve hareketleri senkronize et
    const newStock = Number(result.rows[0].stock || 0);
    const oldStock = Number(cur.stock || 0);
    const newMinStock = Number(result.rows[0].min_stock || 0);
    if (newStock !== oldStock || newMinStock !== Number(cur.min_stock || 0)) {
      const movement =
        newStock !== oldStock
          ? [
              {
                date: new Date().toISOString(),
                type: 'stock_update',
                quantity: newStock - oldStock,
                reason: 'Ürün düzenleme',
              },
            ]
          : [];
      await client.query(
        `INSERT INTO inventory (product_id, current_stock, minimum_stock, maximum_stock, location, last_updated, last_updated_by, movements)
         VALUES ($1,$2,$3,$4,'Ana Depo',now(),$5,$6::jsonb)
         ON CONFLICT (product_id) DO UPDATE SET
           current_stock = EXCLUDED.current_stock,
           minimum_stock = EXCLUDED.minimum_stock,
           maximum_stock = EXCLUDED.maximum_stock,
           last_updated = now(),
           last_updated_by = EXCLUDED.last_updated_by,
           movements = inventory.movements || EXCLUDED.movements`,
        [
          id,
          newStock,
          newMinStock,
          newStock * 10,
          req.user.id,
          JSON.stringify(movement),
        ]
      );
    }

    await client.query('COMMIT');
    await cache.invalidateBusiness(req.user.businessId);
    res.json(mapProduct(result.rows[0]));
  } catch (e) {
    await client.query('ROLLBACK');
    logger.error('product update error:', e);
    return error(res, 500, 'Ürün güncellenirken hata oluştu');
  } finally {
    client.release();
  }
});

router.delete('/:id', requireAuth, async (req, res) => {
  try {
    await pool.query(
      'UPDATE products SET is_active=false, updated_at=now() WHERE id=$1 AND created_by=$2',
      [Number(req.params.id), req.user.businessId]
    );
    await cache.invalidateBusiness(req.user.businessId);
    res.json({ success: true });
  } catch (e) {
    logger.error('product delete error:', e);
    return error(res, 500, 'Ürün silinirken hata oluştu');
  }
});

router.post('/:id/stock', requireAuth, async (req, res) => {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const id = Number(req.params.id);
    const { stock, reason } = req.body || {};

    const prod = await client.query(
      'SELECT id, stock FROM products WHERE id=$1 AND is_active=true AND created_by=$2',
      [id, req.user.businessId]
    );
    if (prod.rowCount === 0) {
      await client.query('ROLLBACK');
      return error(res, 404, 'Ürün bulunamadı');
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
        `INSERT INTO inventory (product_id, current_stock, minimum_stock, maximum_stock, location, last_updated, last_updated_by, movements)
         VALUES ($1,$2,(SELECT min_stock FROM products WHERE id=$1),$3,'Ana Depo',now(),$4,$5::jsonb)
         ON CONFLICT (product_id) DO UPDATE SET
           current_stock = EXCLUDED.current_stock,
           last_updated = now(),
           last_updated_by = EXCLUDED.last_updated_by,
           movements = inventory.movements || EXCLUDED.movements`,
        [
          id,
          newStock,
          newStock * 10,
          req.user.id,
          JSON.stringify([
            {
              date: new Date().toISOString(),
              type: 'manual_update',
              quantity: delta,
              reason: reason || '',
            },
          ]),
        ]
      );
    }

    await client.query('COMMIT');
    await cache.invalidateBusiness(req.user.businessId);
    const updated = await pool.query('SELECT * FROM products WHERE id=$1', [id]);
    res.json(mapProduct(updated.rows[0]));
  } catch (e) {
    await client.query('ROLLBACK');
    logger.error('stock update error:', e);
    return error(res, 500, 'Stok güncellenirken hata oluştu');
  } finally {
    client.release();
  }
});

// Stok hareketleri (inventory.movements JSONB)
router.get('/:id/movements', requireAuth, async (req, res) => {
  try {
    const id = Number(req.params.id);
    const prod = await pool.query(
      'SELECT id, stock, min_stock FROM products WHERE id=$1 AND is_active=true AND created_by=$2',
      [id, req.user.businessId]
    );
    if (prod.rowCount === 0) {
      return error(res, 404, 'Ürün bulunamadı');
    }
    const p = prod.rows[0];
    const result = await pool.query(
      'SELECT movements FROM inventory WHERE product_id=$1',
      [id]
    );
    if (result.rowCount === 0) {
      // Eksik inventory satırını geri doldur (ürün inventory tablosu varken
      // oluşturulmamış ya da CASCADE ile silinmiş olabilir)
      await pool.query(
        `INSERT INTO inventory (product_id, current_stock, minimum_stock, maximum_stock, location, last_updated, movements)
         VALUES ($1,$2,$3,$4,'Ana Depo',now(),'[]')`,
        [p.id, p.stock, p.min_stock, p.stock * 10]
      );
      return res.json([]);
    }
    const movements = result.rows[0].movements || [];
    const ordered = [...movements].reverse();
    const { paging, limit, page, offset } = parsePagination(req.query);
    if (paging) {
      return res.json(paginated(ordered.slice(offset, offset + limit), ordered.length, page, limit));
    }
    res.json(ordered);
  } catch (e) {
    logger.error('movements error:', e);
        return error(res, 500, 'Stok hareketleri yüklenirken hata oluştu');
  }
});

module.exports = router;
