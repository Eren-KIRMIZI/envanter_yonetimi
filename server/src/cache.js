// Redis/Memurai cache katmani (fail-open).
//
// Cache yalnizca okuma yolu icindir; kaynak veri her zaman PostgreSQL'dir.
// Redis ulasilamazsa tum islemler sessizce no-op olur (sunucu cache olmadan
// da calismaya devam eder). Yazma islemleri (satis/stok/veresiye) bu katmani
// KULLANMAZ; onlar dogrudan PostgreSQL transaction'i uzerinden calisir.
//
// Ortam degiskenleri:
//   REDIS_URL      (varsayilan: redis://localhost:6379)
//   CACHE_ENABLED  (false olursa cache tamamen kapatilir)

const { createClient } = require('redis');
const EventEmitter = require('events');

const REDIS_URL = process.env.REDIS_URL || 'redis://localhost:6379';
const ENABLED = process.env.CACHE_ENABLED !== 'false';

let client = null;
let ready = false;
let warned = false;

// Cache invalidation event emitter for SSE
const cacheEmitter = new EventEmitter();

if (ENABLED) {
  client = createClient({
    url: REDIS_URL,
    socket: {
      connectTimeout: 2000,
      reconnectStrategy: (retries) =>
        retries > 5 ? false : Math.min(retries * 200, 1000),
    },
  });

  client.on('ready', () => {
    ready = true;
    warned = false;
    console.log('[cache] Redis/Memurai baglantisi kuruldu');
  });

  client.on('error', (err) => {
    ready = false;
    if (!warned) {
      warned = true;
      console.error(`[cache] Redis baglanti hatasi (cache devre disi): ${err.message}`);
    }
  });

  client.on('end', () => {
    ready = false;
  });

  client.connect().catch(() => {
    // baglanti hatasi 'error' event'i ile ele alinir
  });
} else {
  console.log('[cache] CACHE_ENABLED=false, cache kapatildi');
}

function isReady() {
  return ENABLED && ready;
}

async function getJSON(key) {
  if (!isReady()) return null;
  try {
    const raw = await client.get(key);
    if (raw === null || raw === undefined) return null;
    return JSON.parse(raw);
  } catch (e) {
    return null;
  }
}

async function setJSON(key, value, ttlSeconds) {
  if (!isReady()) return;
  try {
    await client.set(key, JSON.stringify(value), { EX: ttlSeconds });
  } catch (e) {
    // yoksay: cache yazilamadigi yerde kaynak veri yine de dogru
  }
}

async function del(key) {
  if (!isReady()) return;
  try {
    await client.del(key);
  } catch (e) {
    // yoksay
  }
}

// Prefix'le eslesen tum anahtarlari temizler (ornek: public:business:5:products*)
async function flushByPrefix(prefix) {
  if (!isReady()) return;
  try {
    let cursor = '0';
    do {
      const res = await client.scan(cursor, { MATCH: `${prefix}*`, COUNT: 200 });
      cursor = res.cursor;
      if (res.keys.length) await client.del(res.keys);
    } while (cursor !== '0');
  } catch (e) {
    // yoksay
  }
}

// Bir isletmenin verisini degistiren yazma islemlerinden sonra vitrin + dashboard
// cache'ini temizler. Yazmanin kendisi PostgreSQL'de kalir; bu sadece bayat okuma
// onler. Redis kapaliysa no-op'tur.
async function invalidateBusiness(userId) {
  await Promise.all([
    del('public:products'),
    del('public:businesses'),
    del(`public:business:${userId}`),
    flushByPrefix(`public:business:${userId}:products`),
    del(`dash:summary:${userId}`),
  ]);
  
  // SSE için invalidation olayını tetikle
  cacheEmitter.emit('invalidate', String(userId));
}

module.exports = {
  getJSON,
  setJSON,
  del,
  flushByPrefix,
  isReady,
  invalidateBusiness,
  cacheEmitter,
};
