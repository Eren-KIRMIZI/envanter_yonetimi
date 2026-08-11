// Guvenli loglama yardimcilari.
//
// Hassas alanlar (password, token, secret, authorization...) loga YAZILMAZ;
// uzun degerler kirpilir; hata nesneleri stack dahil temizlenir. Bu sayede
// hata mesajlari veya beklenmedik loglar bile sifre/token sizdirmaz.

const SENSITIVE_KEYS =
  /password|passwd|secret|token|authorization|api[_-]?key|cookie|jwt/i;

const MAX_VALUE_LENGTH = 512;

// Tek bir degeri temizler (rekursif). Deger nesnesi/hatasi/primitive olabilir.
function redact(value) {
  if (value === null || value === undefined) return value;
  const t = typeof value;
  if (t === 'string') return truncate(value);
  if (t === 'number' || t === 'boolean' || t === 'bigint') return value;
  if (t === 'function' || t === 'symbol') return `[${t}]`;
  if (value instanceof Error) return redactError(value);
  if (Array.isArray(value)) return value.map(redact);
  if (t === 'object') {
    const out = {};
    for (const [k, v] of Object.entries(value)) {
      out[k] = SENSITIVE_KEYS.test(k) ? '[REDACTED]' : redact(v);
    }
    return out;
  }
  return String(value);
}

function truncate(s) {
  const str = String(s);
  return str.length > MAX_VALUE_LENGTH
    ? `${str.slice(0, MAX_VALUE_LENGTH)}…(kisaltildi)`
    : str;
}

// Hata nesnelerini guvenli bir dusege cevirir.
function redactError(err) {
  const out = {
    name: err && err.name ? String(err.name) : 'Error',
    message: redactMessage(err && err.message),
  };
  if (err && err.status) out.status = err.status;
  if (err && err.code) out.code = String(err.code);
  const stack = err && err.stack ? truncate(String(err.stack)) : undefined;
  if (stack) out.stack = stack;
  return out;
}

// Hata mesajlarindaki "Bearer xxxx" gibi izleri temizler.
function redactMessage(message) {
  const s = String(message || '');
  return s
    .replace(/(Bearer\s+)[A-Za-z0-9._~+/=-]+/gi, '$1[REDACTED]')
    .replace(
      /(password|passwd|secret|token)["']?\s*[:=]\s*["']?[^\s"']+/gi,
      '$1=[REDACTED]'
    );
}

// Istek logu satiri (guvenli): yalnizca method, yol, durum ve sure.
// Query string ve gövde loglanmaz (token/sifre tasima riski).
function requestLine(req, res, durationMs) {
  return `${req.method} ${req.baseUrl}${req.path} -> ${res.statusCode} ${durationMs.toFixed(1)}ms`;
}

function write(level, args) {
  const clean = [...args].map((a) =>
    a instanceof Error ? redactError(a) : redact(a)
  );
  const line = clean
    .map((c) => (typeof c === 'string' ? c : JSON.stringify(c)))
    .join(' ');
  const out = `[${new Date().toISOString()}] [${level.toUpperCase()}] ${line}`;
  if (level === 'error') console.error(out);
  else if (level === 'warn') console.warn(out);
  else console.log(out);
}

const logger = {
  info: (...args) => write('info', args),
  warn: (...args) => write('warn', args),
  error: (...args) => write('error', args),
  redact,
  redactError,
  requestLine,
};

module.exports = logger;
