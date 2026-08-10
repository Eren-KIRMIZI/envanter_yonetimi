const express = require('express');
const multer = require('multer');
const path = require('path');
const fs = require('fs');
const { requireAuth } = require('../middleware/auth');
const { error } = require('../utils/errors');

const router = express.Router();

const uploadDir = path.join(__dirname, '..', '..', 'uploads');
if (!fs.existsSync(uploadDir)) fs.mkdirSync(uploadDir, { recursive: true });

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, uploadDir),
  filename: (req, file, cb) => {
    const ext = path.extname(file.originalname) || '.jpg';
    cb(null, `${Date.now()}_${Math.round(Math.random() * 1e9)}${ext}`);
  },
});

const upload = multer({
  storage,
  limits: { fileSize: 10 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    if (file.mimetype && !file.mimetype.startsWith('image/')) {
      return cb(new Error('Sadece görsel dosyaları yüklenebilir'));
    }
    cb(null, true);
  },
});

// Tek dosya yukleme
router.post('/', requireAuth, upload.single('file'), (req, res) => {
  if (!req.file) return error(res, 400, 'Dosya bulunamadı', 'validation_error');
  const url = `/uploads/${req.file.filename}`;
  res.status(201).json({ url });
});

// Birden fazla dosya yukleme
router.post('/many', requireAuth, upload.array('files', 20), (req, res) => {
  if (!req.files || req.files.length === 0) {
    return error(res, 400, 'Dosya bulunamadı', 'validation_error');
  }
  const urls = req.files.map((f) => `/uploads/${f.filename}`);
  res.status(201).json({ urls });
});

module.exports = router;
