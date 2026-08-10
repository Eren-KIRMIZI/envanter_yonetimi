# Stokya — Envanter Yönetimi

İşletmeler için stok, satış, veresiye, not ve randevu yönetimi sağlayan tam yığın bir uygulama.

**Mimari:** Flutter (istemci) + Node.js / Express (REST API) + PostgreSQL (veri tabanı)


---

## ✨ Özellikler

- 🏠 **Dashboard** — selamlama, istatistik kartları (Toplam Ürün / Veresiye / Bugünkü Satış), 7 günlük satış grafiği, kritik stoklar, sık kullandıklarım, hızlı işlem butonları
- 🔐 **Kimlik Doğrulama** — JWT tabanlı kayıt, giriş, şifre değiştirme, profil yönetimi
- 📦 **Ürün & Stok Yönetimi** — ürün CRUD, kategori, barkod/SKU, görsel yükleme, **alış fiyatı + kâr marjı**, stok güncelleme + **hareket geçmişi**, **favori ürünler**, **kritik stok filtresi**
- 🛒 **Satış** — hızlı satış (Nakit/Kart seçimi), satış kaydı, bugünkü satışlar, ürün bazlı satış istatistikleri (haftalık/aylık/yıllık), **satış iadesi/iptali (stok atomik geri yüklenir)**, satış geçmişinde **ödeme tipi dökümü (Nakit/Kart/Veresiye)** ve iade rozeti
- 📒 **Veresiye** — veresiye oluşturma, borç özeti (Toplam/Ödenen/Kalan), taksitli ödeme, vade takibi, **stok yetersizliği kontrolü**, **WhatsApp hatırlatma**
- 🔍 **Arama** — ürün adı/brand/barkod, kategori filtreleri, **son aramalar**, kamera & USB barkod tarama
- 📝 **Notlar** — not ekleme/düzenleme/silme + yerel bildirim (flutter_local_notifications)
- 📅 **Randevular** — müşteri rezervasyonu, durum yönetimi (pending/confirmed/cancelled/completed)
- 🏪 **İşletme Bul** — herkese açık işletme listesi ve ürün sayfası
- ⚙️ **Ayarlar** — İşletme / Ürünler / Bildirimler / Görünüm / Güvenlik bölümleri

---

## 🎨 Marka & Renk Paleti

| Renk | Hex | Kullanım |
|---|---|---|
| Turuncu | `#f97316` | Birincil vurgu, butonlar, ikonlar |
| Lacivert | `#1e293b` | App bar, başlıklar, koyu zeminler |
| Koyu Lacivert | `#0f172a` | Degrade ve gölge vurguları |

Yeni **Stokya** markası uygulama ikonuna, splash ekranına ve tema geneline işlenmiştir.

---

## 🧱 Teknoloji Yığını

| Katman | Teknoloji |
|---|---|
| İstemci | Flutter, Provider |
| API | Node.js, Express 4 |
| Veri tabanı | PostgreSQL (pg) |
| Kimlik doğrulama | JWT (jsonwebtoken), bcryptjs |
| Dosya yükleme | Multer (yerel disk) |
| Bildirimler | flutter_local_notifications |

---

## Proje Yapısı

```
stokya/
├── lib/                      # Flutter istemci kodu
│   ├── core/
│   │   ├── services/         # ApiClient (REST + JWT + dosya yükleme)
│   │   └── constants/
│   ├── shared/
│   │   ├── models/           # ProductModel, CreditModel, SalesModel, ...
│   │   ├── providers/        # AuthProvider
│   │   └── widgets/
│   └── features/
│       ├── auth/             # giriş, kayıt ekranları
│       ├── products/         # ürün, satış ekranları ve provider'lar
│       ├── credit/           # veresiye ekranları
│       ├── notes/
│       ├── appointments/
│       ├── home/
│       ├── reports/
│       └── settings/
├── server/                   # Node.js / Express backend
│   ├── src/
│   │   ├── index.js          # uygulama girişi (port 3000)
│   │   ├── db.js             # PostgreSQL bağlantı havuzu
│   │   ├── helpers.js        # satır → JSON dönüşümleri
│   │   ├── middleware/auth.js# JWT doğrulama
│   │   └── routes/           # auth, products, sales, credits, notes, appointments, public, upload
│   ├── schema.sql            # veri tabanı şeması (8 tablo)
│   ├── uploads/              # yüklenen görseller (gitignore)
│   └── package.json
├── android/  web/  windows/  # Flutter platform projeleri
└── .gitignore
```

---

## Kurulum

### Ön koşullar
- [Flutter SDK](https://flutter.dev) (3.x)
- [Node.js](https://nodejs.org) (18+)
- [PostgreSQL](https://www.postgresql.org) (14+)

### 1. Veri tabanı

```bash
# Veri tabanını oluştur
createdb -U postgres -h localhost stokya

# Şemayı uygula
cd server
psql -U postgres -h localhost -d stokya -f schema.sql
```

Bağlantı ayarları ortam değişkenleriyle yapılır (`db.js`):

| Değişken | Varsayılan |
|---|---|
| `PGHOST` | `localhost` |
| `PGPORT` | `5432` |
| `PGUSER` | `postgres` |
| `PGPASSWORD` | *(boş)* |
| `PGDATABASE` | `stokya` |

### 2. Backend (API)

```bash
cd server
npm install
npm start          # http://localhost:3000
```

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

> **Demo girişi:** Giriş ekranındaki **"Demo ile Otomatik Giriş"** butonuyla
> `admin@stokya.com` / `admin123` hesabıyla anında giriş yapabilirsiniz.

---

## API Uçları (özet)

| Yöntem | Yol | Açıklama |
|---|---|---|
| POST | `/api/auth/register` | Kayıt |
| POST | `/api/auth/login` | Giriş |
| GET | `/api/auth/me` | Oturum bilgisi |
| POST | `/api/auth/change-password` | Şifre değiştir |
| PUT | `/api/auth/profile` | Profil güncelle |
| GET/POST | `/api/products` | Ürün listele / ekle |
| PUT/DELETE | `/api/products/:id` | Ürün güncelle / sil |
| POST | `/api/products/:id/stock` | Stok güncelle (hareket kaydıyla) |
| GET | `/api/products/low-stock` | Kritik stoktaki ürünler |
| GET | `/api/products/:id/movements` | Ürün stok hareketleri |
| GET/POST | `/api/sales` | Satış listele / ekle |
| POST | `/api/sales/:id/refund` | Satış iade / iptal (stok geri yüklenir) |
| GET | `/api/sales/recent` · `/today` | Son / bugünkü satışlar |
| GET | `/api/sales/daily?days=N` | Günlük satış toplamları (grafik) |
| GET | `/api/sales/product/:id/stats` | Ürün satış istatistikleri |
| GET/POST | `/api/favorites` | Favori ürünler |
| POST/DELETE | `/api/favorites/:productId` | Favori ekle / kaldır |
| GET/POST | `/api/credits` | Veresiye listele / ekle |
| POST | `/api/credits/:id/payments` | Ödeme ekle |
| GET/POST | `/api/notes` · `/api/appointments` | Not / randevu yönetimi |
| GET | `/api/public/businesses` | İşletme listesi (herkese açık) |
| POST | `/api/upload/many` | Görsel yükleme (multipart) |

Tüm korumalı uçlar `Authorization: Bearer <token>` başlığı ister. Hata biçimi: `{"error": "mesaj"}`.

---