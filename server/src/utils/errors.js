// Merkezi hata yardimcilari.
// Tum hata yanitlari tutarli sekilde: { error: { code, message, fieldErrors? } }
//
// Guvenlik: internal hatalarin detayi (stack, sql mesaji vb.) production'da
// istemciye asla gonderilmez; yalnizca sunucu loguna yazilir.

const logger = require('./logger');
const pool = require('../db');

const DEFAULT_CODES = {
  400: 'bad_request',
  401: 'unauthorized',
  403: 'forbidden',
  404: 'not_found',
  409: 'conflict',
  413: 'payload_too_large',
  429: 'too_many_requests',
  500: 'internal_error',
  503: 'service_unavailable',
};

class ApiError extends Error {
  constructor(status, message, code, fieldErrors) {
    super(message);
    this.status = status;
    this.code = code || DEFAULT_CODES[status] || 'bad_request';
    this.fieldErrors = fieldErrors;
  }
}

// Route'larin kullandigi hizli hata yardimcisi.
// error(res, 400, 'Açıklama') -> { error: { code: 'bad_request', message: 'Açıklama' } }
// error(res, 400, 'Açıklama', 'email_exists') -> belirli bir kod ile
function error(res, status, message, code, fieldErrors) {
  // Veritabani erisilemezse route'larin 500'u 503'e yukseltilir (monitoring'in
  // uygulama hatasi ile altyapi hatasini ayirt edebilmesi icin). Baglanti
  // hatasi isaretini db.js sarmalayicisi koyar.
  if (status === 500 && pool.isDbDown && pool.isDbDown()) {
    status = 503;
    code = 'service_unavailable';
    message = 'Veritabanı şu anda erişilemiyor. Lütfen daha sonra tekrar deneyin.';
  }
  const body = {
    error: { code: code || DEFAULT_CODES[status] || 'bad_request', message },
  };
  if (fieldErrors) body.error.fieldErrors = fieldErrors;
  return res.status(status).json(body);
}

// Express 404 yakalayici
function notFound(req, res) {
  return error(res, 404, 'Böyle bir uç bulunamadı', 'not_found');
}

// İç hatanın istemciye gidecek mesajı. Production'da genel mesaj; geliştirme
// ve test ortamlarında detay görünür.
function internalMessage(err) {
  return process.env.NODE_ENV === 'production'
    ? 'Beklenmeyen bir hata oluştu'
    : err.message || 'Beklenmeyen bir hata oluştu';
}

// Express merkezi hata yakalayici
function errorHandler(err, req, res, next) {
  if (err instanceof ApiError) {
    return error(res, err.status, err.message, err.code, err.fieldErrors);
  }

  // Route'lardan firlatilan custom durumlu hatalar (ornek: upload doğrulaması)
  if (err.uploadStatus) {
    return error(res, err.uploadStatus, err.message, err.uploadCode);
  }

  // body-parser: bozuk JSON
  if (err instanceof SyntaxError && err.status === 400 && 'body' in err) {
    return error(res, 400, 'Geçersiz JSON gövdesi', 'invalid_json');
  }

  // body-parser: gövde limiti aşıldı
  if (err.type === 'entity.too.large') {
    return error(res, 413, 'İstek gövdesi çok büyük', 'payload_too_large');
  }

  // Multer hatalari (LIMIT_FILE_SIZE, LIMIT_FILE_COUNT vb.)
  if (err.name === 'MulterError') {
    if (err.code === 'LIMIT_FILE_SIZE') {
      return error(res, 413, 'Dosya boyutu çok büyük', 'file_too_large');
    }
    if (err.code === 'LIMIT_FILE_COUNT') {
      return error(res, 400, 'Çok fazla dosya yüklendi', 'too_many_files');
    }
    if (err.code === 'LIMIT_UNEXPECTED_FILE') {
      return error(res, 400, 'Geçersiz dosya alanı', 'unexpected_file');
    }
    return error(res, 400, 'Dosya yükleme hatası', 'upload_error');
  }

  // Multer fileFilter vb. tarafindan firlatilan 4xx hatalari
  if (err.status && err.status >= 400 && err.status < 500) {
    return error(res, err.status, err.message);
  }

  logger.error('Unhandled error', err);
  return error(res, 500, internalMessage(err), 'internal_error');
}

module.exports = { ApiError, error, notFound, errorHandler, DEFAULT_CODES };
