# Stokya — Envanter & Veresiye Yönetimi

**Projenin Hikayesi**

Düşünün ki bir sanayi bölgesinde yer alan bir işletmesiniz. Acil bir işin ortasında dükkanınızda kablo veya kritik bir malzeme bitti. Normal şartlarda tek tek yan firmaları gezip "Sizde şu parçadan var mı?" diye sormanız, zaman kaybetmeniz gerekirdi. Stokya ile bu zorluk ortadan kalkıyor! Sistemin **Vitrin** özelliği sayesinde, çevrenizdeki diğer işletmelerin herkese açık kataloglarına anında bakabilir, eksik malzemenizi komşunuzdan hızlıca talep edebilir veya kendi ürünlerinizi aynı kolaylıkla diğer işletmelere satabilirsiniz. Bu, Stokya'nın sunduğu **çoğul yarardır**; esnaf arasındaki dayanışmayı ve ticari hızı artırır.

Bununla birlikte, Stokya'nın merkezinde güçlü bir **bireysel yarar** da yatar: İşletmenizin tüm stok verilerini, veresiyelerini, günlük satışlarını ve notlarını tamamen güncel ve düzenli tutmanızı sağlar. Eğer ürünlerinizin diğer işletmeler tarafından görünmesini istemezseniz, vitrin özelliğini kullanmadan (ürünlerinizi gizli tutarak) uygulamanın tüm güçlü envanter ve yönetim araçlarından tamamen izole bir şekilde faydalanmaya devam edebilirsiniz.

---

<img width="1672" height="941" alt="1a" src="https://github.com/user-attachments/assets/1f3dff88-18b8-43a5-a2a4-4f372b142914" />

<img width="1672" height="941" alt="3" src="https://github.com/user-attachments/assets/7e0381c8-ccdd-4c9b-adee-3fcc01d15f89" />

<img width="1449" height="1086" alt="g1" src="https://github.com/user-attachments/assets/9806b5c3-5792-42fd-bf25-0c847665ab98" />

<img width="1358" height="636" alt="4" src="https://github.com/user-attachments/assets/a3551df9-f0ac-475e-9499-d80464b87496" />

<img width="1105" height="616" alt="5" src="https://github.com/user-attachments/assets/e159d73c-20f2-4e83-8e85-ad57d48c5c48" />

<img width="1092" height="630" alt="6" src="https://github.com/user-attachments/assets/53bb2926-eb78-4a3a-8872-3e9826a7307f" />

<img width="628" height="385" alt="7" src="https://github.com/user-attachments/assets/ab717b4d-7c91-4a26-93bc-c7e3d49d4e1f" />

<img width="636" height="429" alt="8" src="https://github.com/user-attachments/assets/0c0993b4-c81a-4af8-92bd-1a87bbdbd5ed" />

<img width="621" height="418" alt="9" src="https://github.com/user-attachments/assets/ca8503bf-1720-43c6-a047-01b213acf8da" />

<img width="1067" height="311" alt="10" src="https://github.com/user-attachments/assets/979de873-0b5f-48d1-9b48-e23a2603d319" />

<img width="1100" height="629" alt="11" src="https://github.com/user-attachments/assets/56493e51-9255-4ec4-9133-ad5a15306eba" />

<img width="1100" height="628" alt="12" src="https://github.com/user-attachments/assets/67045c63-233a-43ee-888a-8f16c6dec93d" />

<img width="1106" height="628" alt="13" src="https://github.com/user-attachments/assets/6e4be315-05cb-4392-8082-15c0c82c6c78" />

---

İşletmeler için stok, satış, veresiye, not ve randevu yönetimi sağlayan tam yığın bir uygulama. Her işletme kendi verisiyle izole çalışır; vitrin (ürün kataloğu ve işletme sayfaları) herkese açıktır.

**Mimari:** Flutter (istemci) + Node.js / Express (REST API) + PostgreSQL (kaynak veri tabanı) + Redis / Memurai (okuma yolu cache)

**Platformlar:** Android · Web · Windows

---

## Özellikler

- **Kimlik Doğrulama & Roller** — JWT tabanlı kayıt, giriş, şifre değiştirme, e-posta değiştirme, profil yönetimi; `admin` / `employee` rolleri (çalışan yalnızca Ana Sayfa / Ürünler / Ayarlar sekmelerini görür)
- **Dashboard** — istatistik kartları (bugünkü ciro, kâr, stok değeri), 7 günlük satış grafiği, kritik stoklar, en çok satan / en az satan ürünler, borçlu müşteriler
- **Ürün & Stok Yönetimi** — ürün CRUD, 10 kategori, barkod/SKU, görsel yükleme, **alış fiyatı + kâr marjı**, stok güncelleme + **hareket geçmişi**, **favori ürünler**, **kritik stok filtresi**
- **Satış** — hızlı satış (**Nakit/Kart** seçimi), veresiye satışları, satış kaydı, bugünkü/son satışlar, **satış iadesi/iptali (stok atomik geri yüklenir)**, ürün bazlı istatistikler (haftalık/aylık/yıllık), ödeme tipi dökümü
- **Veresiye** — veresiye oluşturma (stok otomatik düşer), borç özeti (Toplam/Ödenen/Kalan), taksitli ödeme, **vade takibi (gecikenler otomatik işaretlenir)**, stok yetersizliği kontrolü, **WhatsApp hatırlatma**
- **Notlar** — not ekleme/düzenleme/silme, renkler, **hatırlatma + tekrar** (flutter_local_notifications)
- **Randevular** — **auth'suz müşteri rezervasyonu**, işletme tarafı durum yönetimi (pending/confirmed/cancelled/completed), aynı saat çakışma kontrolü
- **Vitrin (multi-tenant)** — herkese açık işletme listesi, ürün kataloğu, işletme sayfası, ürün detayı (e-posta/telefon iletişim)
- **Raporlar** — düşük stok, veresiye özeti, en çok satan ürünler, aylık özet, satış geçmişi (detaylı bottom sheet'ler)
- **Arama & Tarama** — ürün adı/marka/barkod, kategori filtreleri, **son aramalar**, kamera & **USB barkod** tarama
- **Offline Mod** — bağlantı kesilince mutasyon işlemleri (satış, stok, veresiye...) **kalıcı kuyruğa** alınır, bağlantı geri gelince otomatik senkronize edilir; ayarlardan açılıp kapatılabilir
- **Ayarlar** — işletme bilgileri, ürün liste görünümü, offline senkronizasyon, tema, güvenlik (şifre değiştirme)

---

## Marka & Renk Paleti

| Renk | Hex | Kullanım |
|---|---|---|
| Turuncu | `#f97316` | Birincil vurgu, butonlar, ikonlar |
| Lacivert | `#1e293b` | App bar, başlıklar, koyu zeminler |
| Koyu Lacivert | `#0f172a` | Degrade ve gölge vurguları |

Stokya markası uygulama ikonuna, splash ekranına ve tema geneline işlenmiştir.

---

## Teknoloji Yığını

| Katman | Teknoloji |
|---|---|
| İstemci | Flutter, Provider, http |
| Veri/tercih | shared_preferences (offline kuyruk + ayarlar) |
| Bağlantı | connectivity_plus (online/offline izleme) |
| Barkod | mobile_scanner (kamera), USB barkod dinleyici |
| Görseller | image_picker, cached_network_image |
| Bildirimler | flutter_local_notifications, timezone |
| API | Node.js, Express 4 |
| Veri tabanı | PostgreSQL (pg) + migration sistemi |
| Cache | Redis / Memurai (okuma yolu cache-aside, fail-open) |
| Kimlik doğrulama | JWT (jsonwebtoken), bcryptjs |
| Dosya yükleme | Multer (yerel disk) |

---

## Proje Yapısı

```
stokya/
├── lib/                      # Flutter istemci kodu
│   ├── core/
│   │   ├── services/         # ApiClient (REST + JWT + yükleme), offline kuyruk, bildirim
│   │   ├── providers/        # BaseProvider (hata/loading sarmalayıcı)
│   │   ├── constants/        # AppConstants (renk, kategori tek kaynağı, ayar anahtarları)
│   │   ├── errors/           # AppException / AppErrors
│   │   └── theme/            # Stokya teması (turuncu + lacivert)
│   ├── shared/
│   │   ├── models/           # ProductModel, CreditModel, SalesModel, NoteModel, ...
│   │   ├── providers/        # AuthProvider, AppProvider
│   │   ├── utils/            # platform bağımlı kamera yardımcıları
│   │   └── widgets/          # navigasyon, barkod, görsel, USB dinleyici
│   └── features/
│       ├── auth/             # giriş, kayıt
│       ├── products/         # ürün CRUD, satış, favoriler, tarama ekranı
│       ├── credit/           # veresiye ekranları ve ödeme
│       ├── notes/            # not + hatırlatma
│       ├── appointments/     # randevu (rezervasyon + yönetim)
│       ├── home/             # vitrin (public), dashboard
│       ├── reports/          # rapor sheet'leri
│       ├── scanner/          # kamera barkod tarayıcı
│       └── settings/         # ayarlar
├── server/                   # Node.js / Express backend
│   ├── src/
│   │   ├── index.js          # uygulama girişi (port 3000); migration'ları otomatik uygular
│   │   ├── app.js            # Express uygulaması (testler ayrı proses/portta kullanır)
│   │   ├── db.js             # PostgreSQL bağlantı havuzu
│   │   ├── cache.js          # Redis/Memurai cache katmanı (fail-open; yalnızca okuma yolu)
│   │   ├── pagination.js     # ?page=&limit= yardımcısı (geriye uyumlu dizi/zarf)
│   │   ├── helpers.js        # satır → JSON dönüşümleri
│   │   ├── middleware/auth.js# JWT doğrulama + token imzalama
│   │   ├── routes/           # auth, products, sales, credits, notes, appointments,
│   │   │                     # public, upload, favorites, dashboard
│   │   └── utils/errors.js   # standart hata biçimi ({ error: { code, message } })
│   ├── migrations/           # SQL migration dosyaları (sıralı, idempotent)
│   ├── migrate.js            # migration çalıştırıcı (schema_migrations takibi)
│   ├── schema.sql            # tüm şemayı sıfırdan kuran betik (yıkıcı — yalnızca reset)
│   ├── test/                 # testler (node --test)
│   │   ├── unit/             # saf birim testleri (yardımcılar, doğrulama, cache…)
│   │   ├── integration/      # stokya_test DB'sinde gerçek API (ephemeral port)
│   │   ├── e2e/              # canlı sunucuya karşı smoke (npm start gerekir)
│   │   └── helpers/          # integration ortamı kurulumu
│   ├── uploads/              # yüklenen görseller (gitignore)
│   └── package.json
├── test/                     # Flutter birim testleri
├── android/  web/  windows/  # Flutter platform projeleri
└── .gitignore
```

---

## Kurulum

### Ön koşullar
- [Flutter SDK](https://flutter.dev) (3.x)
- [Node.js](https://nodejs.org) (18+)
- [PostgreSQL](https://www.postgresql.org) (14+)
- [Redis](https://redis.io) veya Windows'ta [Memurai](https://www.memurai.com) — cache için; kurulu değilse uygulama cache'siz, yine de çalışır

### 1. Veri tabanı

```bash
# Veri tabanını oluştur
createdb -U postgres -h localhost stokya
```

Şema **migration'larla** uygulanır; sunucu her başladığında bekleyen migration'ları otomatik çalıştırır:

```bash
cd server
npm install
npm start          # http://localhost:3000 — migration'ları uygular, sonra dinler
```

Alternatif olarak migration'ları elle yönetebilirsiniz:

```bash
npm run migrate          # bekleyen migration'ları uygula
npm run migrate:dry      # ne uygulanacağını listele (değişiklik yapmaz)
npm run initdb           # YIKICI: şemayı sıfırdan kurar (schema.sql — veri kaybolur!)
```

### 2. Ortam değişkenleri (server/.env)

`server/` dizininde `.env` dosyası oluşturun (repo'ya commit edilmez):

| Değişken | Varsayılan | Açıklama |
|---|---|---|
| `PGHOST` | `localhost` | PostgreSQL sunucusu |
| `PGPORT` | `5432` | PostgreSQL portu |
| `PGUSER` | `postgres` | Veri tabanı kullanıcısı |
| `PGPASSWORD` | *(boş)* | Veri tabanı şifresi |
| `PGDATABASE` | `stokya` | Veri tabanı adı |
| `JWT_SECRET` | *(geliştirme varsayılanı)* | Token imzalama anahtarı — **production'da zorunludur** |
| `PORT` | `3000` | API portu |
| `NODE_ENV` | *(boş)* | `production` olursa `JWT_SECRET` zorunlu |
| `SKIP_MIGRATIONS` | *(boş)* | `true` ise açılışta migration çalışmaz |
| `REDIS_URL` | `redis://localhost:6379` | Redis / Memurai adresi (cache) |
| `CACHE_ENABLED` | `true` | `false` ise cache katmanı tamamen kapanır (fail-open) |
| `CORS_ORIGINS` | *(geliştirmede hepsi açık)* | Virgülle ayrılmış izinli origin listesi; **production'da boşsa CORS tamamen kapalıdır** |
| `AUTH_RATE_LIMIT_MAX` | `20` | Login/register için pencere başına istek limiti (brute-force koruması) |
| `PUBLIC_RATE_LIMIT_MAX` | `300` | Herkese açık uçlar için dakika başına istek limiti |
| `MAX_UPLOAD_MB` | `10` | Tek görsel yükleme boyut limiti (bayt cinsinden değil, MB) |
| `TRUST_PROXY` | `false` | Reverse proxy arkasındaysa `true` — rate limit gerçek IP'yi doğru sayar |
| `SYSTEM_ADMIN_EMAIL` | *(boş)* | Verilirse açılışta `role=system` yönetici kullanıcısı oluşturulur (`/api/admin` uçları) |
| `SYSTEM_ADMIN_PASSWORD` | *(boş)* | Sistem yöneticisi şifresi (en az 8 karakter; ikisi birlikte verilmelidir) |

> `JWT_SECRET` tanımlı değilse geliştirme varsayılanı (`stokya-dev-secret`) kullanılır; `NODE_ENV=production` iken tanımsızsa sunucu başlamaz.

Sağlık kontrolü: `GET http://localhost:3000/api/health`

### 3. Flutter istemci

```bash
flutter pub get
flutter run        # varsayılan platformda (Android / Web / Windows)
```

API adresi derleme zamanı tanımlıdır (varsayılan `http://localhost:3000/api`):

```bash
flutter run --dart-define=API_URL=http://localhost:3000/api
```

> **Demo girişi:** Giriş ekranındaki **"Demo ile Otomatik Giriş"** butonu
> `admin@stokya.com` / `admin123` bilgilerini otomatik doldurur (bu hesabın
> veri tabanında kayıtlı olması gerekir — önce kayıt olabilirsiniz).

---

## Testler

| Katman | Komut | Not |
|---|---|---|
| Backend birim | `cd server && npm run test:unit` | Saf birim testleri; DB/sunucu gerektirmez |
| Backend entegrasyon | `cd server && npm run test:integration` | `stokya_test` DB'sini otomatik kurar, ephemeral portta API'ye istek atar (PostgreSQL gerekli) |
| Backend güvenlik | `cd server && npm run test:security` | OWASP odaklı: auth/token, IDOR, tenant izolasyonu, SQL injection, upload saldırıları |
| Backend birim + entegrasyon + güvenlik | `cd server && npm test` | Yukarıdaki üçü birlikte |
| Backend E2E (smoke) | `cd server && npm run test:e2e` | **Sunucu açıkken** çalışır (`npm start`); canlı API'ye istek atar, oluşturduğu verileri sonunda temizler |
| Tüm backend testleri | `cd server && npm run test:all` | birim + entegrasyon + e2e |
| Backend load/perf | `cd server && npm run test:load` | `stokya_test` DB'sinde ephemeral portta okuma-ağırlıklı yük testi; RPS, avg/p95/p99 (istemci + sunucu `MetricsStore`), hata oranı. Parametreler: `--total=500 --concurrency=20 --p95=800 --errorPct=1`. Cache kapalı senaryo: `CACHE_ENABLED=false`. Eşik aşılırsa çıkış kodu 1 |
| Backend ölçek/perf (regresyon) | `cd server && npm run test:scale` | `stokya_test` DB'sine 10K ürün + 100K satış toplu seed eder; `/products`, `/dashboard/summary`, `/sales`, vitrin için istemci p95; kritik sorgularda `sales` üzerinde Seq Scan yakalayıcı; beklenen indexlerin varlığını doğrular; sonunda veriyi temizler. Parametreler: `--products=10000 --sales=100000 --p95=8000 --concurrency=10`. Seq Scan / eksik index / eşik aşımı → çıkış kodu 1 |
| Flutter birim/widget testleri | `flutter test` | Model ayrıştırma, BaseProvider, offline kuyruk (dedup, retry, 401/500/4xx davranışı, `clientOpId` idempotency), hata sınıfları, QR kart widget'ı |
| Flutter app boot (entegrasyon) | `flutter test integration_test -d <cihaz>` | Gerçek cihaz/emülatörde uygulamanın hatasız başladığını doğrular (Android/Windows) |
| Statik analiz | `flutter analyze` | 0 hata hedefi |

---

## API Uçları

Tüm korumalı uçlar `Authorization: Bearer <token>` başlığı ister.
Hata biçimi: `{"error": {"code": "...", "message": "..."}}`.

**Sayfalama:** Liste uçları (`/api/products`, `/api/sales`, `/api/credits`, `/api/notes`, `/api/appointments` ve `/api/products/:id/movements`) isteğe bağlı `?page=1&limit=50` parametrelerini destekler. Parametre verilirse `{ items, total, page, limit, hasMore }` zarfı döner; verilmezse eski davranışla düz dizi döner (geriye uyumlu).

### Kimlik (`/api/auth`)
| Yöntem | Yol | Açıklama |
|---|---|---|
| POST | `/register` | Kayıt (business_name ile işletme oluşturur) |
| POST | `/login` | Giriş |
| GET | `/me` | Oturum bilgisi |
| POST | `/change-password` | Şifre değiştir (mevcut şifre doğrulamasıyla) |
| POST | `/change-email` | E-posta değiştir |
| PUT | `/profile` | Profil güncelle |

### Ürünler & Stok (`/api/products`) — kendi işletmesine özel
| Yöntem | Yol | Açıklama |
|---|---|---|
| GET | `/` | İşletmenin aktif ürünleri |
| POST | `/` | Ürün ekle (inventory satırıyla birlikte) |
| GET | `/low-stock` | Kritik stoktaki ürünler (30 günlük satışla birlikte) |
| PUT | `/:id` | Ürün güncelle (sahibine ait değilse 404) |
| DELETE | `/:id` | Soft delete |
| POST | `/:id/stock` | Stok güncelle (hareket kaydıyla) |
| GET | `/:id/movements` | Stok hareket geçmişi |

### Satışlar (`/api/sales`) — kendi işletmesine özel
| Yöntem | Yol | Açıklama |
|---|---|---|
| GET | `/` · `/recent` · `/today` | Tüm / son / bugünkü satışlar |
| GET | `/daily?days=N` | Günlük toplamlar (grafik) |
| GET | `/top` | En çok satan ürünler |
| GET | `/product/:productId` | Ürün bazlı satışlar |
| GET | `/product/:productId/stats` | Haftalık/aylık/yıllık istatistikler |
| POST | `/` | Satış ekle (`saleType`: `cash`/`card`/`credit`; stok atomik düşer) |
| POST | `/:id/refund` | İade/iptal (stok atomik geri yüklenir; veresiye satışları iade edilemez) |

> **İdempotency:** Satış, veresiye ve ödeme istekleri isteğe bağlı `clientOpId` alanı kabul eder. Aynı `clientOpId` ile gelen tekrar (retry veya başka cihaz) sunucuda **yeni etki yaratmaz**; mevcut kayıt `Idempotent-Replay: true` başlığıyla 200 döner. Flutter offline kuyruğu da her işlemi benzersiz `clientOpId` ile gönderir — çevrimdışı tekrarlarda çift stok düşümü engellenir.

### Veresiye (`/api/credits`) — kendi işletmesine özel
| Yöntem | Yol | Açıklama |
|---|---|---|
| GET | `/` | Veresiye listesi (gecikenler otomatik işaretlenir) |
| POST | `/` | Veresiye ekle (ürün çıkışı + satış kaydı aynı transaction'da) |
| PUT | `/:id` | Güncelle |
| DELETE | `/:id` | Sil |
| POST | `/:id/payments` | Taksit/ödeme ekle |

### Notlar & Randevular — kendi işletmesine özel
| Yöntem | Yol | Açıklama |
|---|---|---|
| GET/POST/PUT/DELETE | `/api/notes` | Not yönetimi (hatırlatma + tekrar) |
| GET | `/api/appointments` | İşletmenin randevuları |
| POST | `/api/appointments` | Müşteri rezervasyonu (**auth'suz**) |
| PUT | `/api/appointments/:id/status` | Durum güncelle (pending/confirmed/cancelled/completed) |
| DELETE | `/api/appointments/:id` | Sil |

### Favoriler
| Yöntem | Yol | Açıklama |
|---|---|---|
| GET | `/api/favorites` | Kullanıcının favori ürünleri |
| POST/DELETE | `/api/favorites/:productId` | Favori ekle / kaldır |

### Dashboard
| Yöntem | Yol | Açıklama |
|---|---|---|
| GET | `/api/dashboard/summary` | Bugün/ay/geçen ay ciro & kâr, stok değeri, kritik stok, top ürünler/müşteriler |

### Vitrin — **herkese açık (public)**
| Yöntem | Yol | Açıklama |
|---|---|---|
| GET | `/api/public/products` | Tüm işletmelerin aktif ürün kataloğu |
| GET | `/api/public/businesses` | İşletme dizini (ürün sayısı + kategoriler) |
| GET | `/api/public/businesses/:id` | İşletme detayı |
| GET | `/api/public/businesses/:id/products` | İşletmeye ait ürünler (`?q=`, `?category=` filtreleri) |

### Dosya yükleme
| Yöntem | Yol | Açıklama |
|---|---|---|
| POST | `/api/upload` | Tek görsel (multipart, 10 MB, yalnızca `image/*`) |
| POST | `/api/upload/many` | Çoklu görsel (en fazla 20 dosya) |

### Diğer
| Yöntem | Yol | Açıklama |
|---|---|---|
| GET | `/api/health` | Sağlık kontrolü |

### Sistem Yönetimi — **yalnızca `role=system`** (normal işletme kullanıcılarına kapalı)
| Yöntem | Yol | Açıklama |
|---|---|---|
| GET | `/api/admin/monitoring` | API latency (avg/P95/P99) + hata oranları, DB sağlığı/bağlantıları, cache durumu, sunucu (uptime, bellek). Auth'suz `401`, işletme kullanıcısıyla `403` |

---

## Performans

- **Vitrin cache (Redis / Memurai):** herkese açık uçlar (`/api/public/products`, `/api/public/businesses`, `/api/public/businesses/:id`, `/api/public/businesses/:id/products`) **60 sn** cache-aside ile sunulur. Aynı veri yüzlerce kullanıcıya tek DB sorgusuyla ulaşır; ilk istek PostgreSQL'den gelir, sonrakiler **HIT**.
- **Dashboard cache:** `/api/dashboard/summary` işletme başına **30 sn** cache'lenir (`dash:summary:{businessId}`) — 9 sorgunun her açılışta tekrar hesaplanması önlenir.
- **Fail-open:** Redis/Memurai kapalıysa cache katmanı sessizce no-op olur; uygulama cache'siz, kaynak veriden çalışmaya devam eder (`CACHE_ENABLED=false` ile de kapatılabilir).
- **Yazma yolu PostgreSQL'de kalır:** satış, stok, veresiye, iade ve tahsilatlar **yalnızca** PostgreSQL transaction'larında çalışır (`FOR UPDATE` stok kilidi, atomik stok düşürme + hareket kaydı). Redis yalnızca cache'dir ve bu yazmaların ardından vitrin + dashboard cache'i temizlenir (stale veri engellenir).
- **Veri tabanı index'leri:** `003_perf_indexes.sql` ile liste/sıralama desenlerine uygun bileşik index'ler (`created_by` + tarih/stok/name) ve `pg_trgm` GIN index'leri (ürün ad/marka/barkod/SKU `ILIKE '%...%'` aramaları) eklendi.
- **N+1 düzeltmeleri:** kritik stok (ürün başına alt sorgu) ve işletme dizini (ürün sayısı + kategoriler) artık tek `GROUP BY` aggregate ile hesaplanır.
- **Sayfalama:** koleksiyon listelerinde `?page=&limit=` (bkz. API Uçları) — 10.000+ ürün/satış senaryoları için istemciye kademeli yükleme imkânı.

---

## Veri İzolasyonu (Çok Kullanıcılı Tasarım)

- Kayıt olan her kullanıcı bir **işletme**dir (`business_name`); `created_by` her tabloda kaydedilir.
- Ürün, satış, veresiye, not ve dashboard sorguları **`created_by` ile filtrelenir** — başka bir işletmenin verisi giriş yapan kullanıcıya **görünmez ve değiştirilemez** (sahibine ait olmayan kayıtlara yapılan mutasyonlar 404 döner).
- **Vitrin** ise bilinçli olarak public'tir: ürün kataloğu (`/api/public/products`), işletme sayfaları ve randevu rezervasyonu kimlik gerektirmez.
- Randevular `business_id` ile, favoriler `user_id` ile izole edilir.

---

## Güvenlik Notları

- `server/.env`, `server/uploads/`, `node_modules/` ve Flutter derleme çıktıları `.gitignore` ile repo dışındadır.
- Şifreler bcryptjs ile hashlenir; JWT 30 gün geçerli, `HS256` algoritmasına kilitlenir (alg confusion saldırıları reddedilir).
- Production'da `JWT_SECRET` ortam değişkeni zorunludur; **en az 32 karakter** olmalıdır (eksikse sunucu başlamaz).
- **Rate limiting (express-rate-limit):** tüm `/api` istekleri 15 dakikada 1000; `/api/auth` 15 dakikada 20; `/api/public` dakikada 300 istek ile sınırlanır. Aşımda `429` + `{ error: { code: 'rate_limited' } }` döner — brute-force ve tarayıcı/bot saldırılarını yavaşlatır.
- **CORS:** production'da yalnızca `CORS_ORIGINS`'te listelenen originlere izin verilir; liste boşsa tarayıcıdan gelen istekler tamamen engellenir. Geliştirmede tüm originler yansıtılır.
- **Güvenlik başlıkları (helmet):** `X-Content-Type-Options: nosniff`, `Referrer-Policy`, `Permissions-Policy`, `X-Frame-Options` vb. tüm yanıtlara eklenir; production'da HSTS de aktif; `X-Powered-By` kaldırılır.
- **Upload doğrulaması magic-bytes ile:** MIME başlığına güvenilmez; dosya imzası (JPEG `FF D8 FF`, PNG, GIF, WEBP) `detectImageType` ile doğrulanır. Farklı imzayla yalan `image/*` MIME gönderilirse `400 unsupported_file_type`. Dosya adı `crypto.randomBytes` ile üretilir — istemci adı kullanılmaz (path traversal / çakışma önlenir). Boyut 10 MB (tek) / 20 dosya (çoklu) ile sınırlıdır (`413` döner).
- **Hata sızıntısı önleme:** production'da beklenmeyen `500` yanıtları genel mesaj döner (`Beklenmeyen bir hata oluştu`); iç hata ayrıntıları yalnızca geliştirme/testte görünür. Standart hata biçimi: `{ error: { code, message } }` (`invalid_json`, `payload_too_large`, `file_too_large`, `validation_error`, ...).
- **Hassas log temizliği:** tüm loglar `logger` üzerinden geçer — `password`, `token`, `authorization`, `secret` gibi alanlar maskelenir (`[REDACTED]`), hata mesajlarındaki `Bearer xxxx` izleri temizlenir, uzun değerler kırpılır. İstek logu yalnızca method/yol/durum/süre içerir (query string ve gövde asla loglanmaz).
- **SQL injection:** tüm sorgular parametrelidir (`$1`, `$2`...); kullanıcıdan gelen hiçbir değer SQL'e dize birleştirmeyle eklenmez.
- **ID doğrulaması:** `:id` / `:productId` taşıyan tüm rotalar önce `validId` ile doğrulanır — metin, `NaN`, negatif veya güvenli olmayan büyük id'ler sorguya girmeden `404` döner (PostgreSQL hata mesajı sızdırılmaz).
- **Kullanıcı numaralandırma önlenir:** login, kayıtlı/kayıtsız e-posta ve yanlış şifre için aynı genel `401 invalid_credentials` mesajını döner; favori ekleme yalnızca kendi aktif ürünlerine izin verir (başka işletmenin ürününe `404`).
- **Yazma atomikliği:** satış, stok, veresiye, iade ve tahsilatlar tek PostgreSQL transaction'ında çalışır; başarısızlıkta tam rollback (ör. çok kalemli veresiyede ikinci kalemin stoku yetmezse birinci kalemin düşümü de geri alınır). Stok satırları `FOR UPDATE` ile kilitlenir — eşzamanlı istekler stoku asla negatife çekemez.
- Yüklemeler yalnızca `image/*` imzası kabul eder ve benzersiz dosya adıyla disk'e yazılır.

---

## Bakım & Operasyon (Ops)

### Yedek (Backup) — yerel disk

`server/scripts/backup.sh` PostgreSQL dump'unu (custom format) ve `server/uploads/` arşivini yerel diske alır, dump'i `pg_restore --list` ile **doğrular**, retention uygular ve log'a yazar. Başarısızlıkta **exit code 1** döner (cron alarmı).

```bash
# Ortam değişkenleri (PGHOST/PGPORT/PGUSER/PGPASSWORD/PGDATABASE, BACKUP_DIR)
BACKUP_DIR=/var/backups/stokya server/scripts/backup.sh
```

Kron (her gün 02:30):

```cron
30 2 * * * /opt/stokya/server/scripts/backup.sh >> /var/log/stokya/backup.log 2>&1
```

- Çıktılar: `$BACKUP_DIR/daily/stokya_<stamp>.dump`, `$BACKUP_DIR/uploads/uploads_<stamp>.tar.gz`
- Retention: `BACKUP_RETENTION_DAYS` (varsayılan 14) günden eski günlük backup'lar silinir.
- Tazelik marker'ı: `$BACKUP_DIR/latest` (monitor tarafından kullanılır).
- Not: `pg_dump`/`pg_restore` CLI araçları sunucuda kurulu olmalıdır.

### Restore / doğrulama

`server/scripts/restore.sh` backup'ın **gerçekten restore edilebildiğini kanıtlar**: dump'i geçici bir `stokya_verify` DB'sine yükler, sanity sorguları (users/products/sales/credits sayıları, migration sayısı, stok ve borç toplamları) çalıştırır ve geçici DB'yi siler.

```bash
# 1) Doğrula (mevcut DB'ye dokunmaz):
server/scripts/restore.sh /var/backups/stokya/daily/stokya_2026-08-11_0230.dump

# 2) Gerçek geri yükleme (mevcut PGDATABASE'ini EZER - önce backup alın!):
server/scripts/restore.sh <dump.dump> <uploads.tar.gz> --apply
```

Başarısızlıkta exit code 1; sorun çıkarsa geçici DB otomatik silinir.

### Sağlık/uyarı monitor

`server/scripts/monitor.sh` sistem admin kredisiyle `/api/admin/monitoring` ucunu yoklar; `api/db/cache` sağlığı, 5xx oranı ve son backup'ın tazeliği (26 saat) kontrol edilir. Sorun varsa **exit code 1** + log satırı.

```bash
SYSTEM_ADMIN_EMAIL=x SYSTEM_ADMIN_PASSWORD=y server/scripts/monitor.sh
```

Kron (5 dakikada bir):

```cron
*/5 * * * * /opt/stokya/server/scripts/monitor.sh >> /var/log/stokya/monitor.log 2>&1
```

### Ortam değişkenleri

Tüm değişkenler `server/.env.example` içinde açıklamalarıyla listelenmiştir. Kopyalayın ve production değerleriyle doldurun:

```bash
cp server/.env.example server/.env   # .env Git'e ASLA eklenmez
```

### Migration prosedürü

```bash
cd server
npm run migrate          # bekleyen migration'ları tek transaction'da uygular
npm run migrate:dry      # sadece bekleyenleri listeler, uygulamaz
```

- Migration'lar ileri-yönlü (forward-only)'dur; **rollback = önceki backup'tan restore**.
- Uygulama açılışta bekleyen migration'ları otomatik uygular (`SKIP_MIGRATIONS=true` ile atlanır).
- Migration başarısız olursa transaction tamamen geri alınır, uygulama başlamaz (exit 1) — veri bütünlüğü korunur.

### Sunucu yeniden başlatma / acil kapatma

```bash
# Yeniden başlatma (process manager örneği: systemd)
sudo systemctl restart stokya
# Acil durum kapatma
sudo systemctl stop stokya
```

### Sistem admin hesabı oluşturma/değiştirme

`SYSTEM_ADMIN_EMAIL` + `SYSTEM_ADMIN_PASSWORD` env'lerini ayarlayın ve sunucuyu yeniden başlatın; açılışta hesap oluşturulur/güncellenir. Şifre değişimi = env'i değiştir + restart. `/api/admin/monitoring` yalnızca bu hesapla erişilebilir.
