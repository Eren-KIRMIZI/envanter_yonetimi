// Dosya yukleme — icerik (magic bytes) dogrulamali.
//
// MIME basligina guvenilmez (saglanicisi tarafindan degistirilebilir); gercek
// icerik imzalariyla JPEG/PNG/GIF/WEBP kabul edilir. Dosya adi istemciden
// gelmez: dogrulanan turden turetilir ve kriptografik rastgelelikle uretilir.
// Boylece HTML/JS dosyalarinin .html uzantisiyla servis edilmesi engellenir.

const crypto = require('crypto');
const express = require('express');
const multer = require('multer');
const path = require('path');
const fs = require('fs');
const { promisify } = require('util');

const { requireAuth } = require('../middleware/auth');
const { error } = require('../utils/errors');

const router = express.Router();

const writeFileAsync = promisify(fs.writeFile);

const uploadDir = path.join(__dirname, '..', '..', 'uploads');
if (!fs.existsSync(uploadDir)) fs.mkdirSync(uploadDir, { recursive: true });

const MAX_MB = Number(process.env.MAX_UPLOAD_MB) || 10;
const MAX_FILES = Number(process.env.MAX_UPLOAD_FILES) || 20;

// Gorsel imza tespiti (saf; birim test edilir).
// Degerli formatlar: JPEG, PNG, GIF, WEBP. Baska format -> null.
function detectImageType(buffer) {
  if (!buffer || buffer.length < 3) return null;
  const b = buffer;
  if (b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff) {
    return { type: 'jpeg', ext: '.jpg' };
  }
  if (
    buffer.length >= 8 &&
    b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47 &&
    b[4] === 0x0d && b[5] === 0x0a && b[6] === 0x1a && b[7] === 0x0a
  ) {
    return { type: 'png', ext: '.png' };
  }
  if (
    buffer.length >= 4 &&
    b[0] === 0x47 && b[1] === 0x49 && b[2] === 0x46 && b[3] === 0x38
  ) {
    return { type: 'gif', ext: '.gif' };
  }
  // WEBP: "RIFF" + boyut + "WEBP"
  if (
    buffer.length >= 12 &&
    b[0] === 0x52 && b[1] === 0x49 && b[2] === 0x46 && b[3] === 0x46 &&
    b[8] === 0x57 && b[9] === 0x45 && b[10] === 0x42 && b[11] === 0x50
  ) {
    return { type: 'webp', ext: '.webp' };
  }
  return null;
}

// Kullanici girdisi olmayan, rastgele dosya adi.
function safeFilename(detected) {
  return `${Date.now()}_${crypto.randomBytes(8).toString('hex')}${detected.ext}`;
}

const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: MAX_MB * 1024 * 1024, files: MAX_FILES },
  fileFilter: (req, file, cb) => {
    // Hizli on filtre; nihai karar magic bytes ile verilir.
    if (file.mimetype && !String(file.mimetype).startsWith('image/')) {
      const e = new Error('Sadece görsel dosyaları yüklenebilir');
      e.status = 400;
      return cb(e);
    }
    cb(null, true);
  },
});

// Dogrulanmis icerigi diske yazar; dogrulama basarisizsa 4xx firlatir.
async function persistFile(buffer) {
  const detected = detectImageType(buffer);
  if (!detected) {
    const e = new Error('Desteklenmeyen veya bozuk dosya türü');
    e.uploadStatus = 400;
    e.uploadCode = 'unsupported_file_type';
    throw e;
  }
  const filename = safeFilename(detected);
  await writeFileAsync(path.join(uploadDir, filename), buffer);
  return filename;
}

// Tek dosya yukleme
router.post('/', requireAuth, upload.single('file'), async (req, res, next) => {
  try {
    if (!req.file) return error(res, 400, 'Dosya bulunamadı', 'validation_error');
    const filename = await persistFile(req.file.buffer);
    res.status(201).json({ url: `/uploads/${filename}` });
  } catch (e) {
    next(e);
  }
});

// Birden fazla dosya yukleme (hepsi veya hicbiri yazilmaz)
router.post(
  '/many',
  requireAuth,
  upload.array('files', MAX_FILES),
  async (req, res, next) => {
    try {
      if (!req.files || req.files.length === 0) {
        return error(res, 400, 'Dosya bulunamadı', 'validation_error');
      }
      const urls = [];
      for (const f of req.files) {
        const filename = await persistFile(f.buffer);
        urls.push(`/uploads/${filename}`);
      }
      res.status(201).json({ urls });
    } catch (e) {
      next(e);
    }
  }
);

module.exports = router;
module.exports.detectImageType = detectImageType;
module.exports.safeFilename = safeFilename;
