// Istek metrikleri ve istek loglamasi.
//
// Her HTTP isteginin durumu ve suresi pencere icinde tutulur; bu veri
// /api/admin/monitoring ucu tarafindan (API latency/error rate) kullanilir.
// Log satirlari guvenlidir: query string ve gövde asla yazilmaz.

const logger = require('./utils/logger');

const DEFAULT_WINDOW_MS = 5 * 60 * 1000; // 5 dakika

class MetricsStore {
  constructor(windowMs = DEFAULT_WINDOW_MS) {
    this.windowMs = windowMs;
    this.samples = []; // { t, status, ms }
  }

  record(status, ms) {
    this.samples.push({ t: Date.now(), status, ms });
    this._trim();
  }

  _trim() {
    const cutoff = Date.now() - this.windowMs;
    let i = 0;
    while (i < this.samples.length && this.samples[i].t < cutoff) i++;
    if (i > 0) this.samples.splice(0, i);
  }

  // Pencere anlik gorunumu. En cok 2000 ornek tutulur (bellek guvenligi).
  snapshot() {
    this._trim();
    const samples = this.samples.slice(-2000);
    const n = samples.length;
    if (n === 0) {
      return {
        total: 0,
        avgMs: 0,
        p95: 0,
        p99: 0,
        error4xx: 0,
        error5xx: 0,
        errorRate4xx: 0,
        errorRate5xx: 0,
        windowMs: this.windowMs,
      };
    }
    const durs = samples.map((s) => s.ms).sort((a, b) => a - b);
    const sum = durs.reduce((a, b) => a + b, 0);
    // Nearest-rank yuzdelik: p=0.95, n=100 -> 95. eleman (index 94)
    const pct = (p) =>
      durs[Math.max(0, Math.ceil(p * durs.length) - 1)] || 0;
    const e4 = samples.filter((s) => s.status >= 400 && s.status < 500).length;
    const e5 = samples.filter((s) => s.status >= 500).length;
    return {
      total: n,
      avgMs: Math.round((sum / n) * 10) / 10,
      p95: pct(0.95),
      p99: pct(0.99),
      error4xx: e4,
      error5xx: e5,
      errorRate4xx: Math.round((e4 / n) * 10000) / 10000,
      errorRate5xx: Math.round((e5 / n) * 10000) / 10000,
      windowMs: this.windowMs,
    };
  }
}

const metrics = new MetricsStore();

// Express ara katmani: sureyi olc, metrik kaydet, guvenli log yaz.
function requestLogger(req, res, next) {
  const start = process.hrtime.bigint();
  res.on('finish', () => {
    const ms = Number(process.hrtime.bigint() - start) / 1e6;
    metrics.record(res.statusCode, ms);
    // Test ciktisini gurultuden korumak icin yalnizca gercek ortamlarda log.
    if (process.env.NODE_ENV !== 'test') {
      logger.info(logger.requestLine(req, res, ms));
    }
  });
  next();
}

module.exports = { MetricsStore, metrics, requestLogger, DEFAULT_WINDOW_MS };
