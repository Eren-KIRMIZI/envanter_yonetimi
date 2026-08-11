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

module.exports = { validId, idParamValidator };
