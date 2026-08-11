# Stokya Deployment Rehberi

Bu doküman Stokya uygulamasını üretim ortamına alma adımlarını açıklar.

---

## Gereksinimler

| Araç | Minimum Sürüm |
|------|--------------|
| Node.js | 22 LTS |
| PostgreSQL | 16 |
| Redis | 7 (opsiyonel; yoksa in-memory çalışır) |
| Flutter | 3.22+ |
| Docker + Docker Compose | v2 (opsiyonel) |

---

## 1. Ortam Değişkenleri

`server/.env` dosyasını oluşturun (`.env.example` baz alınabilir):

```env
# Uygulama
NODE_ENV=production
PORT=3000

# Güvenlik (mutlaka değiştirin!)
JWT_SECRET=guclu-rastgele-bir-secret-buraya
JWT_REFRESH_SECRET=baska-bir-guclu-secret-buraya

# PostgreSQL
PGHOST=localhost
PGPORT=5432
PGDATABASE=stokya
PGUSER=stokya_user
PGPASSWORD=guclu-veritabani-sifresi

# Redis (opsiyonel)
REDIS_URL=redis://localhost:6379

# Rate Limiting
RATE_LIMIT_GLOBAL_MAX=200
RATE_LIMIT_AUTH_MAX=10

# Swagger Docs (prod'da kapat)
ENABLE_DOCS=false

# Proxy (Nginx/Caddy arkasında çalışıyorsa true yapın)
TRUST_PROXY=true
```

---

## 2. Docker ile Kurulum (Önerilen)

```bash
# Ortam değişkenlerini ayarlayın
cp server/.env.example server/.env
# .env dosyasını düzenleyin

# Tüm servisleri başlat
docker compose up -d

# Log takibi
docker compose logs -f api

# Güncelleme
docker compose pull
docker compose up -d --build
```

API `http://localhost:3000/api/health` adresinden erişilebilir.  
Swagger docs (ENABLE_DOCS=true ise): `http://localhost:3000/api/docs`

---

## 3. Manuel Kurulum (Docker olmadan)

### 3.1 Veritabanı Hazırlığı

```bash
# PostgreSQL'e bağlan ve kullanıcı/veritabanı oluştur
psql -U postgres -c "CREATE USER stokya_user WITH PASSWORD 'sifreni-yaz';"
psql -U postgres -c "CREATE DATABASE stokya OWNER stokya_user;"

# Şemayı uygula
psql -U stokya_user -d stokya -f server/schema.sql
```

### 3.2 Sunucu Başlatma

```bash
cd server
npm ci --omit=dev

# Migration'ları uygula ve başlat
npm start
```

### 3.3 Süreç Yönetimi (PM2)

```bash
npm install -g pm2

pm2 start src/index.js --name stokya-api --instances 2
pm2 save
pm2 startup
```

---

## 4. Flutter (Mobil) Derleme

```bash
cd flutter_app   # ya da projenizin kök dizini

# Ortama göre API URL'ini ayarlayın
# lib/core/constants/app_constants.dart içindeki baseUrl'i güncelleyin

# Android APK
flutter build apk --release

# iOS IPA
flutter build ipa --release

# Web
flutter build web --release
```

---

## 5. Nginx Örnek Yapılandırması

```nginx
server {
    listen 80;
    server_name api.stokya.com;

    location / {
        proxy_pass http://localhost:3000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    location /uploads/ {
        alias /app/uploads/;
        expires 30d;
        add_header Cache-Control "public, immutable";
    }
}
```

SSL için [Certbot](https://certbot.eff.org/) kullanımı önerilir.

---

## 6. Veritabanı Migrasyonları

Migration dosyaları `server/migrations/` dizinindedir. Sunucu her başladığında otomatik uygulanır. Manuel çalıştırmak için:

```bash
cd server
npm run migrate
```

---

## 7. Güvenlik Kontrol Listesi

- [ ] `JWT_SECRET` ve `JWT_REFRESH_SECRET` rastgele ve güçlü
- [ ] `NODE_ENV=production` olarak ayarlı
- [ ] `ENABLE_DOCS=false` (prod'da Swagger kapalı)
- [ ] PostgreSQL şifresi güçlü ve dışarıya açık port yok
- [ ] Redis şifre koruması açık
- [ ] Nginx / güvenlik duvarı yapılandırması tamamlandı
- [ ] SSL sertifikası aktif
- [ ] `uploads/` dizininin yedeklenmesi sağlandı

---

## 8. İzleme

Uygulama `/api/health` endpoint'i sağlar. Uptime Robot, Better Uptime veya benzeri bir servis ile izleyebilirsiniz.

Admin panelinden aktif SSE bağlantı sayısı ve sistem durumu görüntülenebilir:  
`GET /api/admin/sse-stats` (Admin JWT gerekli)
