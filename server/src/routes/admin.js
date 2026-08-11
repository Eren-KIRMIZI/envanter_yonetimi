// Sistem yoneticisi uclari — normal isletme kullanicilarina kapali.
// GET /api/admin/monitoring: API latency/error, DB, cache ve sunucu sagligi.

const express = require('express');
const pool = require('../db');
const cache = require('../cache');
const { requireSystemAdmin } = require('../middleware/auth');
const { error } = require('../utils/errors');
const { metrics } = require('../monitoring');

const router = express.Router();

// Router seviyesinde koruma: bu moduldeki tum rotalar sistem admin ister.
router.use(requireSystemAdmin);

router.get('/monitoring', async (req, res) => {
  try {
    // DB sagligi: SELECT 1 cevap suresi + havuz dolulugu
    let db = { healthy: false };
    try {
      const t0 = Date.now();
      await pool.query('SELECT 1');
      db = {
        healthy: true,
        latencyMs: Date.now() - t0,
        active: Math.max(0, pool.totalCount - pool.idleCount),
        idle: pool.idleCount,
        total: pool.totalCount,
      };
    } catch (_) {
      // db.healthy=false olarak kalir
    }

    // Cache sagligi (fail-open: kapaliysa disabled rapor edilir)
    const cacheEnabled = cache.isReady();
    let cacheHealth = { enabled: cacheEnabled, healthy: false };
    if (cacheEnabled) {
      try {
        await cache.getJSON('__monitor_ping__');
        cacheHealth.healthy = true;
      } catch (_) {
        cacheHealth.healthy = false;
      }
    }

    const { cacheEmitter } = require('../cache');

    const api = metrics.snapshot();
    const mem = process.memoryUsage();

    res.json({
      time: new Date().toISOString(),
      api: {
        healthy: api.total > 0 && api.errorRate5xx < 0.05,
        ...api,
      },
      db,
      cache: cacheHealth,
      server: {
        uptimeSec: Math.round(process.uptime()),
        node: process.version,
        pid: process.pid,
        activeSSEConnections: cacheEmitter.activeSSEConnections || 0,
        memoryMB: {
          rss: Math.round((mem.rss / 1048576) * 10) / 10,
          heap: Math.round((mem.heapUsed / 1048576) * 10) / 10,
        },
      },
    });
  } catch (e) {
    console.error('monitoring error:', e);
    return error(res, 500, 'İzleme verisi yüklenirken hata oluştu');
  }
});

module.exports = router;
