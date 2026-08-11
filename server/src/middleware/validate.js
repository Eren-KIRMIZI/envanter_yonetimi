// Parametre dogrulama — id gibi numeric kimliklerin guvenli ayristirilmasi.
//
// Gecersiz id ler (metin, NaN, negatif, asiri buyuk) dogrudan sorguya
// girmeden 404'e cevrilir; boylece PostgreSQL "invalid input syntax" hatalari
// uretilmez ve hata mesaji sizdirilmaz.

const { error } = require('../utils/errors');

// Pozitif guvenli tam sayi olan id yi dondurur, degilse null.
function validId(value) {
  const n = Number(value);
  return Number.isSafeInteger(n) && n > 0 ? n : null;
}

// Express router.param icin dogrulayici uretici.
function idParamValidator() {
  return (req, res, next, value) => {
    if (validId(value) === null) return error(res, 404, 'Kayıt bulunamadı');
    next();
  };
}

function validateProduct(req, res, next) {
  const { name, price, stock, minStock } = req.body || {};
  if (!name || String(name).trim() === '') {
    return error(res, 400, 'Ürün adı zorunludur', 'validation_error');
  }
  if (price !== undefined && Number(price) < 0) {
    return error(res, 400, 'Fiyat 0\'dan küçük olamaz', 'validation_error');
  }
  if (stock !== undefined && Number(stock) < 0) {
    return error(res, 400, 'Stok 0\'dan küçük olamaz', 'validation_error');
  }
  if (minStock !== undefined && Number(minStock) < 0) {
    return error(res, 400, 'Minimum stok 0\'dan küçük olamaz', 'validation_error');
  }
  next();
}

function validateSale(req, res, next) {
  const { quantity, unitPrice } = req.body || {};
  if (quantity !== undefined && Number(quantity) <= 0) {
    return error(res, 400, 'Satış miktarı 0\'dan büyük olmalıdır', 'validation_error');
  }
  if (unitPrice !== undefined && Number(unitPrice) < 0) {
    return error(res, 400, 'Birim fiyat 0\'dan küçük olamaz', 'validation_error');
  }
  next();
}

function validateCredit(req, res, next) {
  const { customerName, totalAmount } = req.body || {};
  if (!customerName || String(customerName).trim() === '') {
    return error(res, 400, 'Müşteri adı zorunludur', 'validation_error');
  }
  if (totalAmount !== undefined && Number(totalAmount) <= 0) {
    return error(res, 400, 'Toplam tutar 0\'dan büyük olmalıdır', 'validation_error');
  }
  next();
}

module.exports = { validId, idParamValidator, validateProduct, validateSale, validateCredit };
