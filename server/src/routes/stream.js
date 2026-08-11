const express = require('express');
const router = express.Router();
const { requireAuth: auth } = require('../middleware/auth');
const { cacheEmitter } = require('../cache');

// Sınırsız dinleyiciye izin ver, çünkü her client bir listener ekler
cacheEmitter.setMaxListeners(0);
// Aktif bağlantı sayısını tutmak için
cacheEmitter.activeSSEConnections = cacheEmitter.activeSSEConnections || 0;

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
  cacheEmitter.activeSSEConnections++;

  // Kullanıcının ID'sini (işletme ID'sini) auth'dan alıyoruz
  const businessId = String(req.user.businessId);

  // Olay dinleyici fonksiyonu
  const onInvalidate = (invalidatedUserId) => {
    // Sadece bu kullanıcının işletmesi güncellendiyse olay gönder
    if (String(invalidatedUserId) === businessId) {
      res.write(`data: {"type":"invalidate"}\n\n`);
    }
  };

  cacheEmitter.on('invalidate', onInvalidate);

  // Heartbeat mekanizması (30 saniyede bir ping göndererek proxy timeout'u önler)
  const pingInterval = setInterval(() => {
    res.write(':\n\n'); // SSE comment formatı ping için uygundur
  }, 30000);

  // İstemci bağlantıyı kestiğinde dinleyiciyi ve intervali temizle
  req.on('close', () => {
    cacheEmitter.removeListener('invalidate', onInvalidate);
    clearInterval(pingInterval);
    cacheEmitter.activeSSEConnections--;
  });
});

module.exports = router;
