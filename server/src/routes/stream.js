const express = require('express');
const router = express.Router();
const auth = require('../middleware/auth');
const { cacheEmitter } = require('../cache');

// SSE Endpoint: /api/stream
// İstemciler bu uca bağlanıp olayları dinleyecek
router.get('/', auth, (req, res) => {
  // SSE (Server-Sent Events) için gerekli başlıklar
  res.writeHead(200, {
    'Content-Type': 'text/event-stream',
    'Cache-Control': 'no-cache',
    'Connection': 'keep-alive',
  });

  // Client'a bağlantının açıldığını bildiren ilk mesaj
  res.write('data: {"type":"connected"}\n\n');

  // Kullanıcının ID'sini (işletme ID'sini) auth'dan alıyoruz
  const businessId = String(req.user.id);

  // Olay dinleyici fonksiyonu
  const onInvalidate = (invalidatedUserId) => {
    // Sadece bu kullanıcının işletmesi güncellendiyse olay gönder
    if (String(invalidatedUserId) === businessId) {
      res.write(`data: {"type":"invalidate"}\n\n`);
    }
  };

  cacheEmitter.on('invalidate', onInvalidate);

  // İstemci bağlantıyı kestiğinde dinleyiciyi temizle
  req.on('close', () => {
    cacheEmitter.removeListener('invalidate', onInvalidate);
  });
});

module.exports = router;
