// Merkezi hata yardimcilari.
// Tum hata yanitlari tutarli sekilde: { error: { code, message, fieldErrors? } }

const DEFAULT_CODES = {
  400: 'bad_request',
  401: 'unauthorized',
  403: 'forbidden',
  404: 'not_found',
  409: 'conflict',
  500: 'internal_error',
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

// Express merkezi hata yakalayici
function errorHandler(err, req, res, next) {
  if (err instanceof ApiError) {
    return error(res, err.status, err.message, err.code, err.fieldErrors);
  }
  // Multer vb. tarafindan firlatilan 4xx hatalari
  if (err.status && err.status >= 400 && err.status < 500) {
    return error(res, err.status, err.message);
  }
  console.error('Unhandled error:', err);
  return error(res, 500, err.message || 'Beklenmeyen bir hata oluştu', 'internal_error');
}

module.exports = { ApiError, error, notFound, errorHandler, DEFAULT_CODES };
