import 'dart:math';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../errors/app_exception.dart';

/// Mock veri katmani.
///
/// `--dart-define=MOCK_DATA=true` ile aktiflesir. Gercek sunucuya istek
/// atmadan tum modullerin (dashboard, urun, satis, veresiye, not, randevu,
/// favori, vitrin, profil) gercekci ve dolu gorunmesini saglar. Veriler
/// bellek ici saklanir; islemler (satis ekleme, stok dusme, veresiye odeme
/// vb.) gercek davranisi taklit edecek sekilde guncellenir.
class MockApi {
  MockApi._();

  /// Demo oturumu bilgileri (giris ekraninda bu kimliklerle de giris yapilabilir).
  static const String demoEmail = 'demo@stokya.app';
  static const String demoPassword = 'demo1234';

  static bool _initialized = false;
  static int _nextId = 1000;

  static late DateTime _now;
  static late List<Map<String, dynamic>> _products;
  static late List<Map<String, dynamic>> _sales;
  static late List<Map<String, dynamic>> _credits;
  static late List<Map<String, dynamic>> _notes;
  static late List<Map<String, dynamic>> _appointments;
  static late List<Map<String, dynamic>> _publicBusinesses;
  static late Set<String> _favorites;
  static late Map<String, dynamic> _demoUser;

  static String _iso(DateTime dt) => dt.toIso8601String();

  /// Testlerde durumu sifirlar (her test kendi izole verisiyle baslar).
  @visibleForTesting
  static void reset() {
    _initialized = false;
    _nextId = 1000;
    _now = DateTime.now();
    _products = [];
    _sales = [];
    _credits = [];
    _notes = [];
    _appointments = [];
    _publicBusinesses = [];
    _favorites = {};
    _demoUser = {};
  }

  static void _ensure() {
    if (_initialized) return;
    _initialized = true;
    _now = DateTime.now();
    _demoUser = {
      'id': '1',
      'email': demoEmail,
      'name': 'Ahmet Yılmaz',
      'role': 'admin',
      'businessName': 'Stokya Market',
      'phone': '0555 000 00 00',
      'createdAt': _iso(_now.subtract(const Duration(days: 120))),
      'lastLoginAt': _iso(_now),
      'isActive': true,
    };

    _seedProducts();
    _seedSales();
    _seedCredits();
    _seedNotes();
    _seedAppointments();
    _seedPublicBusinesses();
    _favorites = {'1', '3', '6'};
  }

  static void _seedProducts() {
    // Sıra önemli: satış seed'i index'lere göre ürün seçer.
    final now = _now;
    String ts(int daysAgo) => _iso(now.subtract(Duration(days: daysAgo)));

    Map<String, dynamic> p({
      required String id,
      required String name,
      required String brand,
      required String barcode,
      required String sku,
      required String description,
      required double price,
      required double purchasePrice,
      required String unit,
      required double stock,
      required double minStock,
      required String category,
      List<String> images = const [],
    }) {
      return {
        'id': id,
        'name': name,
        'brand': brand,
        'barcode': barcode,
        'sku': sku,
        'description': description,
        'price': price,
        'purchasePrice': purchasePrice,
        'unit': unit,
        'stock': stock,
        'minStock': minStock,
        'imageUrls': ['https://placehold.co/600x600/EEEEEE/31343C.png?text=${Uri.encodeComponent(name)}'],
        'category': category,
        'createdAt': ts(90),
        'updatedAt': ts(1),
        'createdBy': '1',
        'isActive': true,
        'metadata': null,
      };
    }

    _products = [
      p(
        id: '1',
        name: 'Akülü Matkap 12V',
        brand: 'Bosch',
        barcode: '8690000000011',
        sku: 'MAT-12V-BOS',
        description: '2 Akülü, taşıma çantası dahil',
        price: 240.0,
        purchasePrice: 180.0,
        unit: 'adet',
        stock: 3,
        minStock: 5,
        category: 'Elektrikli Aletler',
        images: ['https://picsum.photos/seed/stokya1/600/600'],
      ),
      p(
        id: '2',
        name: 'Matkap Ucu Seti',
        brand: 'Kraft',
        barcode: '8690000000028',
        sku: 'UC-50Lİ-KRT',
        description: '50 parça, HSS metal+ahşap',
        price: 45.9,
        purchasePrice: 30.0,
        unit: 'adet',
        stock: 120,
        minStock: 20,
        category: 'El Aletleri',
      ),
      p(
        id: '3',
        name: 'Çelik Vidalar 4x40 (100\'lü)',
        brand: 'Kraft',
        barcode: '8690000000035',
        sku: 'VİD-4X40-KRT',
        description: 'Paslanmaz çelik, kutu',
        price: 12.5,
        purchasePrice: 8.0,
        unit: 'paket',
        stock: 60,
        minStock: 30,
        category: 'Hırdavat',
      ),
      p(
        id: '4',
        name: 'Ahşap Verniği 0.75L',
        brand: 'Dyomax',
        barcode: '8690000000042',
        sku: 'VER-075-DYM',
        description: 'Mat, şeffaf, iç mekan',
        price: 89.0,
        purchasePrice: 62.0,
        unit: 'adet',
        stock: 0,
        minStock: 10,
        category: 'Boya',
      ),
      p(
        id: '5',
        name: 'Derz Dolgusu 5kg',
        brand: 'Baufix',
        barcode: '8690000000059',
        sku: 'DERZ-5KG-BFX',
        description: 'Beyaz, esnek derz dolgusu',
        price: 145.0,
        purchasePrice: 98.0,
        unit: 'adet',
        stock: 4,
        minStock: 6,
        category: 'İnşaat',
        images: ['https://picsum.photos/seed/stokya2/600/600'],
      ),
      p(
        id: '6',
        name: 'Kombinasyon Anahtarı 10mm',
        brand: 'Gedore',
        barcode: '8690000000066',
        sku: 'KOM-10-GDR',
        description: 'Krom vanadyum, açık+bilezik',
        price: 34.0,
        purchasePrice: 22.0,
        unit: 'adet',
        stock: 45,
        minStock: 10,
        category: 'El Aletleri',
      ),
      p(
        id: '7',
        name: 'LED Tavan Armatürü 18W',
        brand: 'Legrand',
        barcode: '8690000000073',
        sku: 'LED-18W-LGR',
        description: '4000K, 6500 lm, kare',
        price: 219.0,
        purchasePrice: 165.0,
        unit: 'adet',
        stock: 18,
        minStock: 8,
        category: 'Elektrik',
        images: ['https://picsum.photos/seed/stokya3/600/600'],
      ),
      p(
        id: '8',
        name: 'Pense 8" Kargaburun',
        brand: 'Knipex',
        barcode: '8690000000080',
        sku: 'KAR-8-KNX',
        description: 'Uzun kargaburun, izole',
        price: 320.0,
        purchasePrice: 240.0,
        unit: 'adet',
        stock: 2,
        minStock: 5,
        category: 'El Aletleri',
      ),
      p(
        id: '9',
        name: 'Beyaz Çimento 25kg',
        brand: 'Ünal',
        barcode: '8690000000097',
        sku: 'ÇİM-25-ÜNL',
        description: 'Beyaz çimento, torba',
        price: 210.0,
        purchasePrice: 175.0,
        unit: 'çuval',
        stock: 25,
        minStock: 10,
        category: 'İnşaat',
      ),
      p(
        id: '10',
        name: 'Cam Yıkama 1L',
        brand: 'Chaikin',
        barcode: '8690000000103',
        sku: 'CAM-1L-CHK',
        description: 'Lekesiz parlaklık',
        price: 42.0,
        purchasePrice: 28.0,
        unit: 'litre',
        stock: 80,
        minStock: 20,
        category: 'Temizlik',
      ),
      p(
        id: '11',
        name: 'Kombi Hortumu 90cm',
        brand: 'Beka',
        barcode: '8690000000110',
        sku: 'KOMH-90-BKA',
        description: 'Paslanmaz örgülü, çift rakor',
        price: 160.0,
        purchasePrice: 120.0,
        unit: 'adet',
        stock: 7,
        minStock: 4,
        category: 'Tesisat',
      ),
      p(
        id: '12',
        name: 'Rulo Çöp Torbası (50\'li)',
        brand: 'Çetin',
        barcode: '8690000000127',
        sku: 'ÇT-50-ÇTN',
        description: '55x65 cm, siyah, kalın',
        price: 95.0,
        purchasePrice: 70.0,
        unit: 'paket',
        stock: 12,
        minStock: 6,
        category: 'Temizlik',
      ),
    ];
  }

  static Map<String, dynamic> _sale({
    required String id,
    required Map<String, dynamic> p,
    required double quantity,
    required double unitPrice,
    required DateTime date,
    required String saleType,
    String? creditId,
    bool refunded = false,
    String? refundReason,
  }) {
    return {
      'id': id,
      'productId': p['id'],
      'productName': p['name'],
      'quantity': quantity,
      'unitPrice': unitPrice,
      'totalPrice': quantity * unitPrice,
      'saleDate': _iso(date),
      'createdBy': '1',
      'creditId': creditId,
      'saleType': saleType,
      'purchasePrice': p['purchasePrice'],
      'status': refunded ? 'refunded' : 'completed',
      'refundedAt': refunded ? _iso(date) : null,
      'refundReason': refundReason,
    };
  }

  static void _seedSales() {
    _sales = [];
    final rnd = Random(42);
    final types = ['cash', 'card', 'credit', 'cash', 'cash', 'card'];
    int counter = 0;
    String sid() => '${100 + (++counter)}';

    // Son 45 günün geçmişi (her gün 1-3 satış).
    for (var d = 44; d >= 1; d--) {
      final count = 1 + rnd.nextInt(3);
      for (var c = 0; c < count; c++) {
        final p = _products[rnd.nextInt(_products.length)];
        final qty = 1 + rnd.nextInt(4).toDouble();
        final date =
            _now.subtract(Duration(days: d, hours: rnd.nextInt(10), minutes: rnd.nextInt(60)));
        _sales.add(_sale(
          id: sid(),
          p: p,
          quantity: qty,
          unitPrice: (p['price'] as double),
          date: date,
          saleType: types[rnd.nextInt(types.length)],
        ));
      }
    }

    // Bugün: KPI'ların dolu görünmesi için 4 satış.
    for (var c = 0; c < 4; c++) {
      final p = _products[rnd.nextInt(_products.length)];
      final qty = 1 + rnd.nextInt(3).toDouble();
      final date = _now.subtract(Duration(hours: rnd.nextInt(8), minutes: rnd.nextInt(59)));
      _sales.add(_sale(
        id: sid(),
        p: p,
        quantity: qty,
        unitPrice: (p['price'] as double),
        date: date,
        saleType: types[rnd.nextInt(types.length)],
      ));
    }

    // Bir iade edilmiş satış (rapor/iade arayüzünü gösterir).
    final rp = _products[2];
    _sales.add(_sale(
      id: sid(),
      p: rp,
      quantity: 2,
      unitPrice: (rp['price'] as double),
      date: _now.subtract(const Duration(days: 5, hours: 3)),
      saleType: 'cash',
      refunded: true,
      refundReason: 'Yanlış ürün gönderildi',
    ));
  }

  static void _seedCredits() {
    _credits = [
      {
        'id': '11',
        'customerName': 'Mehmet',
        'customerSurname': 'Yılmaz',
        'customerPhone': '0532 111 22 33',
        'items': [
          {
            'productId': '1',
            'productName': 'Akülü Matkap 12V',
            'quantity': 1.0,
            'unitPrice': 240.0,
            'unit': 'adet',
            'totalPrice': 240.0,
          },
          {
            'productId': '7',
            'productName': 'LED Tavan Armatürü 18W',
            'quantity': 1.0,
            'unitPrice': 210.0,
            'unit': 'adet',
            'totalPrice': 210.0,
          },
        ],
        'totalAmount': 450.0,
        'paidAmount': 200.0,
        'remainingAmount': 250.0,
        'createdAt': _iso(_now.subtract(const Duration(days: 20))),
        'dueDate': _iso(_now.subtract(const Duration(days: 10))),
        'status': 'active',
        'notes': 'Tadilat ödemesi',
        'createdBy': '1',
        'payments': [
          {
            'amount': 200.0,
            'date': _iso(_now.subtract(const Duration(days: 8))),
            'method': 'cash',
            'notes': '',
            'receivedBy': '1',
          },
        ],
      },
      {
        'id': '12',
        'customerName': 'Ayşe',
        'customerSurname': 'Kaya',
        'customerPhone': '0542 333 44 55',
        'items': [
          {
            'productId': '5',
            'productName': 'Derz Dolgusu 5kg',
            'quantity': 2.0,
            'unitPrice': 145.0,
            'unit': 'adet',
            'totalPrice': 290.0,
          },
        ],
        'totalAmount': 290.0,
        'paidAmount': 0.0,
        'remainingAmount': 290.0,
        'createdAt': _iso(_now.subtract(const Duration(days: 3))),
        'dueDate': _iso(_now.add(const Duration(days: 7))),
        'status': 'active',
        'notes': '',
        'createdBy': '1',
        'payments': [],
      },
      {
        'id': '13',
        'customerName': 'Fatma',
        'customerSurname': 'Demir',
        'customerPhone': '0536 555 66 77',
        'items': [
          {
            'productId': '9',
            'productName': 'Beyaz Çimento 25kg',
            'quantity': 1.0,
            'unitPrice': 180.0,
            'unit': 'çuval',
            'totalPrice': 180.0,
          },
        ],
        'totalAmount': 180.0,
        'paidAmount': 180.0,
        'remainingAmount': 0.0,
        'createdAt': _iso(_now.subtract(const Duration(days: 30))),
        'dueDate': _iso(_now.subtract(const Duration(days: 5))),
        'status': 'paid',
        'notes': 'Tamamlandı',
        'createdBy': '1',
        'payments': [
          {
            'amount': 180.0,
            'date': _iso(_now.subtract(const Duration(days: 2))),
            'method': 'card',
            'notes': '',
            'receivedBy': '1',
          },
        ],
      },
      {
        'id': '14',
        'customerName': 'Ali',
        'customerSurname': 'Çelik',
        'customerPhone': '0533 777 88 99',
        'items': [
          {
            'productId': '7',
            'productName': 'LED Tavan Armatürü 18W',
            'quantity': 3.0,
            'unitPrice': 210.0,
            'unit': 'adet',
            'totalPrice': 630.0,
          },
        ],
        'totalAmount': 630.0,
        'paidAmount': 150.0,
        'remainingAmount': 480.0,
        'createdAt': _iso(_now.subtract(const Duration(days: 12))),
        'dueDate': _iso(_now.add(const Duration(days: 5))),
        'status': 'active',
        'notes': '',
        'createdBy': '1',
        'payments': [
          {
            'amount': 150.0,
            'date': _iso(_now.subtract(const Duration(days: 9))),
            'method': 'cash',
            'notes': '',
            'receivedBy': '1',
          },
        ],
      },
    ];
  }

  static void _seedNotes() {
    _notes = [
      {
        'id': '21',
        'title': 'Tedarikçi görüşmesi',
        'content': 'Boya siparişi Çarşamba günü gelecek. İrsaliyeyi kontrol et.',
        'createdAt': _iso(_now.subtract(const Duration(days: 3))),
        'updatedAt': null,
        'colorValue': 0xFF2196F3,
        'createdBy': '1',
        'isActive': true,
        'reminderDateTime': _iso(DateTime(_now.year, _now.month, _now.day, 9, 0)
            .add(const Duration(days: 1))),
        'hasReminder': true,
        'repeatType': 'none',
        'customDays': null,
        'notificationId': null,
      },
      {
        'id': '22',
        'title': 'Haftalık stok sayımı',
        'content': 'Cumartesi kapalı olduktan sonra vidalar ve çiviler sayılacak.',
        'createdAt': _iso(_now.subtract(const Duration(days: 1))),
        'updatedAt': null,
        'colorValue': 0xFFFF9800,
        'createdBy': '1',
        'isActive': true,
        'reminderDateTime': null,
        'hasReminder': false,
        'repeatType': 'weekly',
        'customDays': null,
        'notificationId': null,
      },
      {
        'id': '23',
        'title': 'Vitrin güncellemesi',
        'content': 'Fiyat etiketleri yenilendi, vitrin düzeni güncel.',
        'createdAt': _iso(_now.subtract(const Duration(days: 6))),
        'updatedAt': _iso(_now.subtract(const Duration(days: 2))),
        'colorValue': 0xFF4CAF50,
        'createdBy': '1',
        'isActive': true,
        'reminderDateTime': null,
        'hasReminder': false,
        'repeatType': 'none',
        'customDays': null,
        'notificationId': null,
      },
    ];
  }

  static void _seedAppointments() {
    _appointments = [
      {
        'id': '31',
        'businessId': '1',
        'customerName': 'Ahmet Yılmaz',
        'customerPhone': '0532 111 22 33',
        'customerEmail': null,
        'appointmentDate': _iso(DateTime(_now.year, _now.month, _now.day, 10, 30)),
        'status': 'confirmed',
        'notes': 'Verme siparişi',
        'createdAt': _iso(_now.subtract(const Duration(days: 2))),
      },
      {
        'id': '32',
        'businessId': '1',
        'customerName': 'Elif Şahin',
        'customerPhone': '0544 222 11 00',
        'customerEmail': 'elif@example.com',
        'appointmentDate': _iso(DateTime(_now.year, _now.month, _now.day, 14, 0)),
        'status': 'pending',
        'notes': null,
        'createdAt': _iso(_now.subtract(const Duration(days: 1))),
      },
      {
        'id': '33',
        'businessId': '1',
        'customerName': 'Murat Aksoy',
        'customerPhone': '0538 444 55 66',
        'customerEmail': null,
        'appointmentDate': _iso(DateTime(_now.year, _now.month, _now.day + 1, 9, 30)),
        'status': 'confirmed',
        'notes': 'Vitrin danışmanlığı',
        'createdAt': _iso(_now.subtract(const Duration(hours: 6))),
      },
      {
        'id': '34',
        'businessId': '1',
        'customerName': 'Selin Arslan',
        'customerPhone': '0537 888 99 00',
        'customerEmail': null,
        'appointmentDate': _iso(DateTime(_now.year, _now.month, _now.day - 1, 11, 0)),
        'status': 'completed',
        'notes': null,
        'createdAt': _iso(_now.subtract(const Duration(days: 3))),
      },
      {
        'id': '35',
        'businessId': '1',
        'customerName': 'Burak Kurt',
        'customerPhone': '0531 000 11 22',
        'customerEmail': null,
        'appointmentDate': _iso(DateTime(_now.year, _now.month, _now.day - 2, 16, 0)),
        'status': 'cancelled',
        'notes': 'Müşteri iptal etti',
        'createdAt': _iso(_now.subtract(const Duration(days: 4))),
      },
    ];
  }

  static void _seedPublicBusinesses() {
    final activeProducts =
        _products.where((p) => p['isActive'] == true).toList();
    final categories = activeProducts
        .map((p) => p['category'] as String)
        .toSet()
        .toList()
      ..sort();

    _publicBusinesses = [
      {
        'id': '1',
        'email': demoEmail,
        'name': 'Ahmet Yılmaz',
        'role': 'admin',
        'businessName': 'Stokya Market',
        'phone': '0555 000 00 00',
        'createdAt': _iso(_now.subtract(const Duration(days: 120))),
        'lastLoginAt': _iso(_now),
        'isActive': true,
        'productCount': activeProducts.length,
        'categories': categories,
      },
      {
        'id': '2',
        'email': 'zeynep@ornek.com',
        'name': 'Zeynep',
        'role': 'admin',
        'businessName': 'Kadın & Aksesuar',
        'phone': '0543 123 45 67',
        'createdAt': _iso(_now.subtract(const Duration(days: 200))),
        'lastLoginAt': _iso(_now.subtract(const Duration(days: 2))),
        'isActive': true,
        'productCount': 6,
        'categories': ['Aksesuar', 'Giyim'],
      },
      {
        'id': '3',
        'email': 'hasan@ornek.com',
        'name': 'Hasan',
        'role': 'admin',
        'businessName': 'Demirci Hırdavat',
        'phone': '0536 987 65 43',
        'createdAt': _iso(_now.subtract(const Duration(days: 300))),
        'lastLoginAt': _iso(_now.subtract(const Duration(days: 1))),
        'isActive': true,
        'productCount': 4,
        'categories': ['Hırdavat', 'Elektrik'],
      },
    ];
  }

  // ---- Router ----

  static dynamic handle(String method, String path, Map<String, dynamic>? body) {
    _ensure();
    final qIdx = path.indexOf('?');
    final query = qIdx >= 0
        ? Uri.splitQueryString(path.substring(qIdx + 1))
        : const <String, String>{};
    final route = qIdx >= 0 ? path.substring(0, qIdx) : path;
    final segs = route.split('/').where((s) => s.isNotEmpty).toList();

    List<String>? params(List<String> pattern) {
      if (segs.length != pattern.length) return null;
      final out = <String>[];
      for (var i = 0; i < segs.length; i++) {
        if (pattern[i] == ':id') {
          out.add(segs[i]);
        } else if (pattern[i] != segs[i]) {
          return null;
        }
      }
      return out;
    }

    int queryInt(String key, int fallback) =>
        int.tryParse(query[key] ?? '') ?? fallback;

    // ---- Auth ----
    if (segs.isNotEmpty && segs.first == 'auth') {
      switch (route) {
        case '/auth/login':
        case '/auth/register':
          return {'user': Map.of(_demoUser), 'token': 'mock_token_demo'};
        case '/auth/me':
          return {'user': Map.of(_demoUser)};
        case '/auth/change-password':
          return {'success': true};
        case '/auth/change-email':
          _demoUser['email'] = (body?['newEmail'] ?? _demoUser['email']);
          return {'user': Map.of(_demoUser)};
        case '/auth/profile':
          if (body?.containsKey('name') == true) _demoUser['name'] = body!['name'];
          if (body?.containsKey('businessName') == true) {
            _demoUser['businessName'] = body!['businessName'];
          }
          if (body?.containsKey('phone') == true) _demoUser['phone'] = body!['phone'];
          return {'user': Map.of(_demoUser)};
      }
    }

    // ---- Ürünler ----
    final pp = params(['products', ':id', 'stock']);
    if (pp != null) return _handleStock(pp[0], body);

    final pm = params(['products', ':id', 'movements']);
    if (pm != null) return _movements(pm[0]);

    final pu = params(['products', ':id']);
    if (pu != null) return _handleProduct(pu[0], method, body);

    if (segs.length == 1 && segs.first == 'products') {
      return _handleProducts(method, body);
    }

    // ---- Satışlar ----
    if (segs.isNotEmpty && segs.first == 'sales') {
      final stats = params(['sales', 'product', ':id', 'stats']);
      if (stats != null) return _productStats(stats[0]);

      final byProduct = params(['sales', 'product', ':id']);
      if (byProduct != null) return _salesByProduct(byProduct[0]);

      if (route == '/sales/recent') {
        return _recentSales(queryInt('limit', 50));
      }
      if (route == '/sales/today') return _todaySales();
      if (route == '/sales/daily') return _dailySales(queryInt('days', 7));
      if (route == '/sales/top') {
        return _topSales(days: queryInt('days', 30), limit: queryInt('limit', 10));
      }

      final refund = params(['sales', ':id', 'refund']);
      if (refund != null) return _refundSale(refund[0], body);

      if (route == '/sales') {
        if (method == 'POST') return _createSale(body);
        return _allSales();
      }
    }

    // ---- Dashboard ----
    if (route == '/dashboard/summary') return _dashboardSummary();

    // ---- Veresiye ----
    if (segs.isNotEmpty && segs.first == 'credits') {
      final payment = params(['credits', ':id', 'payments']);
      if (payment != null) return _addPayment(payment[0], body);

      final one = params(['credits', ':id']);
      if (one != null) return _handleCredit(one[0], method, body);

      if (route == '/credits') {
        if (method == 'POST') return _createCredit(body);
        return _credits;
      }
    }

    // ---- Notlar ----
    if (segs.isNotEmpty && segs.first == 'notes') {
      final one = params(['notes', ':id']);
      if (one != null) return _handleNote(one[0], method, body);
      if (route == '/notes') {
        if (method == 'POST') return _createNote(body);
        return _notes.where((n) => n['isActive'] == true).toList();
      }
    }

    // ---- Randevular ----
    if (segs.isNotEmpty && segs.first == 'appointments') {
      final status = params(['appointments', ':id', 'status']);
      if (status != null) {
        _findAppointment(status[0])?['status'] = (body?['status'] ?? 'pending');
        return {'success': true};
      }

      final one = params(['appointments', ':id']);
      if (one != null) {
        if (method == 'DELETE') {
          _appointments.removeWhere((a) => a['id'] == one[0]);
          return {'success': true};
        }
        return _findAppointment(one[0]);
      }

      if (route == '/appointments') {
        if (method == 'POST') return _createAppointment(body);
        return _appointments;
      }
    }

    // ---- Favoriler ----
    if (segs.isNotEmpty && segs.first == 'favorites') {
      final one = params(['favorites', ':id']);
      if (one != null) {
        if (method == 'POST') _favorites.add(one[0]);
        if (method == 'DELETE') _favorites.remove(one[0]);
        return {'success': true};
      }
      return _favorites.toList();
    }

    // ---- Vitrin (public) ----
    if (segs.isNotEmpty && segs.first == 'public') {
      if (route == '/public/products') {
        return _products.where((p) => p['isActive'] == true).toList();
      }
      if (route == '/public/businesses') return _publicBusinesses;

      final bp = params(['public', 'businesses', ':id', 'products']);
      if (bp != null) return _businessProducts(bp[0]);

      final b = params(['public', 'businesses', ':id']);
      if (b != null) {
        final found = _publicBusinesses
            .where((x) => x['id'] == b[0])
            .toList();
        if (found.isEmpty) {
          throw ApiException(404, 'İşletme bulunamadı', code: 'not_found');
        }
        return found.first;
      }
    }

    // ---- Dosya yükleme ----
    if (route == '/upload/many') {
      return {
        'urls': [
          'https://picsum.photos/seed/upload_${DateTime.now().millisecondsSinceEpoch % 10000}/600/600',
        ],
      };
    }

    // Bilinmeyen rotalar: hata yerine bos veri donerek ekranin cokmemesini sagla.
    return method == 'GET' ? [] : {'success': true};
  }

  // ---- Product handlers ----

  static dynamic _handleProducts(String method, Map<String, dynamic>? body) {
    if (method == 'POST') {
      final now = _iso(_now);
      final id = '${_nextId++}';
      final product = <String, dynamic>{
        'id': id,
        'name': body?['name'] ?? '',
        'brand': body?['brand'] ?? '',
        'barcode': body?['barcode'] ?? '',
        'sku': body?['sku'] ?? '',
        'description': body?['description'] ?? '',
        'price': (body?['price'] ?? 0.0).toDouble(),
        'purchasePrice': (body?['purchasePrice'] ?? 0.0).toDouble(),
        'unit': body?['unit'] ?? 'adet',
        'stock': (body?['stock'] ?? 0.0).toDouble(),
        'minStock': (body?['minStock'] ?? 5.0).toDouble(),
        'imageUrls': (body?['imageUrls'] as List? ?? []).cast<String>(),
        'category': body?['category'] ?? 'Nalburiye',
        'createdAt': now,
        'updatedAt': now,
        'createdBy': '1',
        'isActive': true,
        'metadata': body?['metadata'],
      };
      _products.add(product);
      return product;
    }
    final list = _products.where((p) => p['isActive'] == true).toList();
    list.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
    return list;
  }

  static dynamic _handleProduct(
    String id,
    String method,
    Map<String, dynamic>? body,
  ) {
    final product = _findProduct(id);
    if (product == null) {
      throw ApiException(404, 'Ürün bulunamadı', code: 'product_not_found');
    }
    if (method == 'DELETE') {
      product['isActive'] = false;
      return {'success': true};
    }
    // PUT: gelen alanlari guncelle.
    const fields = [
      'name',
      'brand',
      'barcode',
      'sku',
      'description',
      'price',
      'purchasePrice',
      'unit',
      'stock',
      'minStock',
      'imageUrls',
      'category',
      'metadata',
    ];
    for (final key in fields) {
      if (body?.containsKey(key) == true) {
        product[key] = body![key];
      }
    }
    product['updatedAt'] = _iso(_now);
    return product;
  }

  static dynamic _handleStock(String id, Map<String, dynamic>? body) {
    final product = _findProduct(id);
    if (product == null) {
      throw ApiException(404, 'Ürün bulunamadı', code: 'product_not_found');
    }
    product['stock'] = (body?['stock'] ?? 0.0).toDouble();
    product['updatedAt'] = _iso(_now);
    return product;
  }

  static List<Map<String, dynamic>> _movements(String id) {
    final product = _findProduct(id);
    if (product == null) {
      throw ApiException(404, 'Ürün bulunamadı', code: 'product_not_found');
    }
    final list = <Map<String, dynamic>>[
      {
        'date': _iso(_now.subtract(const Duration(days: 90))),
        'type': 'purchase',
        'quantity': (product['stock'] as double) +
            _sales
                .where((s) =>
                    s['productId'] == id && s['status'] != 'refunded')
                .fold<double>(0, (sum, s) => sum + (s['quantity'] as double)),
        'reason': 'Başlangıç stoğu',
      },
    ];
    for (final s in _sales.where((s) => s['productId'] == id)) {
      list.add({
        'date': s['saleDate'],
        'type': s['status'] == 'refunded' ? 'refund' : 'sale',
        'quantity': s['status'] == 'refunded'
            ? (s['quantity'] as double)
            : -(s['quantity'] as double),
        'reason': s['status'] == 'refunded'
            ? (s['refundReason'] ?? 'İade')
            : (s['productName'] ?? ''),
      });
    }
    return list.reversed.toList();
  }

  // ---- Sales handlers ----

  static List<Map<String, dynamic>> _allSales() {
    final list = List<Map<String, dynamic>>.from(_sales);
    list.sort((a, b) => (b['saleDate'] as String).compareTo(a['saleDate'] as String));
    return list;
  }

  static List<Map<String, dynamic>> _recentSales(int limit) =>
      _allSales().take(limit).toList();

  static List<Map<String, dynamic>> _todaySales() {
    final start = _iso(DateTime(_now.year, _now.month, _now.day));
    return _allSales()
        .where((s) =>
            s['status'] != 'refunded' &&
            (s['saleDate'] as String).compareTo(start) >= 0)
        .toList();
  }

  static List<Map<String, dynamic>> _salesByProduct(String id) => _allSales()
      .where((s) => s['productId'] == id)
      .toList();

  static List<Map<String, dynamic>> _dailySales(int days) {
    final result = <Map<String, dynamic>>[];
    final active = _sales.where((s) => s['status'] != 'refunded');
    for (var i = days - 1; i >= 0; i--) {
      final day = _now.subtract(Duration(days: i));
      final dayStr =
          '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      final rows = active.where((s) {
        final sd = DateTime.parse(s['saleDate'] as String);
        return sd.year == day.year && sd.month == day.month && sd.day == day.day;
      }).toList();
      double total = 0;
      double profit = 0;
      for (final s in rows) {
        total += (s['totalPrice'] as double);
        profit += ((s['unitPrice'] as double) -
                    (s['purchasePrice'] as double? ?? 0.0)) *
                (s['quantity'] as double);
      }
      result.add({
        'day': dayStr,
        'total': total,
        'profit': profit,
        'count': rows.length,
      });
    }
    return result;
  }

  static List<Map<String, dynamic>> _topSales({int days = 30, int limit = 10}) {
    final cutoff = _now.subtract(Duration(days: days));
    final active = _sales.where((s) =>
        s['status'] != 'refunded' &&
        DateTime.parse(s['saleDate'] as String).isAfter(cutoff));
    final grouped = <String, Map<String, dynamic>>{};
    for (final s in active) {
      final key = (s['productId'] ?? '').toString();
      final g = grouped.putIfAbsent(key, () => {
            'product_id': key,
            'product_name': s['productName'],
            'quantity': 0.0,
            'total': 0.0,
            'profit': 0.0,
            'count': 0,
          });
      g['quantity'] = (g['quantity'] as double) + (s['quantity'] as double);
      g['total'] = (g['total'] as double) + (s['totalPrice'] as double);
      g['profit'] = (g['profit'] as double) +
          ((s['unitPrice'] as double) - (s['purchasePrice'] as double? ?? 0.0)) *
              (s['quantity'] as double);
      g['count'] = (g['count'] as int) + 1;
    }
    final list = grouped.values.toList()
      ..sort((a, b) => (b['quantity'] as double).compareTo(a['quantity'] as double));
    return list.take(limit).toList();
  }

  static Map<String, Map<String, dynamic>> _productStats(String id) {
    final now = _now;
    final week = now.subtract(const Duration(days: 7));
    final month = DateTime(now.year, now.month - 1, now.day);
    final year = DateTime(now.year - 1, now.month, now.day);
    final sales = _sales.where((s) =>
        s['productId'] == id && s['status'] != 'refunded');

    Map<String, dynamic> summarize(DateTime since) {
      double quantity = 0;
      double amount = 0;
      double profit = 0;
      int count = 0;
      for (final s in sales) {
        if (DateTime.parse(s['saleDate'] as String).isBefore(since)) continue;
        count++;
        quantity += (s['quantity'] as double);
        amount += (s['totalPrice'] as double);
        profit += ((s['unitPrice'] as double) -
                    (s['purchasePrice'] as double? ?? 0.0)) *
                (s['quantity'] as double);
      }
      return {'count': count, 'quantity': quantity, 'amount': amount, 'profit': profit};
    }

    return {
      'weekly': summarize(week),
      'monthly': summarize(month),
      'yearly': summarize(year),
    };
  }

  static Map<String, dynamic> _createSale(Map<String, dynamic>? body) {
    final qty = (body?['quantity'] ?? 0.0).toDouble();
    final unitPrice = (body?['unitPrice'] ?? 0.0).toDouble();
    if (qty <= 0) {
      throw ApiException(400, 'Miktar pozitif bir sayı olmalı', code: 'validation_error');
    }
    if (unitPrice < 0) {
      throw ApiException(400, 'Birim fiyat negatif olamaz', code: 'validation_error');
    }
    final productId = (body?['productId'] ?? '').toString();
    final product = _findProduct(productId);
    if (product == null) {
      throw ApiException(404, 'Ürün bulunamadı', code: 'product_not_found');
    }
    final currentStock = (product['stock'] as double);
    if (qty > currentStock) {
      throw ApiException(400, 'Stok yetersiz', code: 'insufficient_stock');
    }
    product['stock'] = currentStock - qty;

    final sale = _sale(
      id: '${_nextId++}',
      p: product,
      quantity: qty,
      unitPrice: unitPrice,
      date: _now,
      saleType: body?['saleType'] ?? 'cash',
      creditId: body?['creditId']?.toString(),
    );
    _sales.add(sale);
    return sale;
  }

  static Map<String, dynamic> _refundSale(String id, Map<String, dynamic>? body) {
    final sale = _sales.where((s) => s['id'] == id).toList();
    if (sale.isEmpty) {
      throw ApiException(404, 'Satış bulunamadı', code: 'sale_not_found');
    }
    final s = sale.first;
    if (s['status'] == 'refunded') {
      throw ApiException(400, 'Bu satış zaten iade edilmiş', code: 'already_refunded');
    }
    if (s['saleType'] == 'credit') {
      throw ApiException(400, 'Veresiye satışları iade edilemez',
          code: 'credit_refund_not_allowed');
    }
    final product = _findProduct((s['productId'] ?? '').toString());
    if (product != null) {
      product['stock'] = (product['stock'] as double) + (s['quantity'] as double);
    }
    s['status'] = 'refunded';
    s['refundedAt'] = _iso(_now);
    s['refundReason'] = (body?['reason'] ?? 'Satış iptali');
    return s;
  }

  // ---- Dashboard ----

  static Map<String, dynamic> _dashboardSummary() {
    final now = _now;
    final todayStart = DateTime(now.year, now.month, now.day);
    final monthStart = DateTime(now.year, now.month, 1);
    final lastMonthStart = DateTime(now.year, now.month - 1, 1);
    final active = _sales.where((s) => s['status'] != 'refunded');

    Map<String, dynamic> summarize(DateTime since, [DateTime? before]) {
      double amount = 0;
      int count = 0;
      double profit = 0;
      for (final s in active) {
        final sd = DateTime.parse(s['saleDate'] as String);
        if (sd.isBefore(since)) continue;
        if (before != null && !sd.isBefore(before)) continue;
        count++;
        amount += (s['totalPrice'] as double);
        profit += ((s['unitPrice'] as double) -
                    (s['purchasePrice'] as double? ?? 0.0)) *
                (s['quantity'] as double);
      }
      return {'amount': amount, 'count': count, 'profit': profit};
    }

    double stockValue = 0;
    for (final p in _products.where((p) => p['isActive'] == true)) {
      stockValue += (p['stock'] as double) * (p['purchasePrice'] as double);
    }

    final cutoff = _now.subtract(const Duration(days: 30));
    double sold30(String pid) => active
        .where((s) =>
            s['productId'] == pid &&
            DateTime.parse(s['saleDate'] as String).isAfter(cutoff))
        .fold<double>(0, (sum, s) => sum + (s['quantity'] as double));

    final lowStock = _products
        .where((p) =>
            p['isActive'] == true &&
            (p['stock'] as double) <= (p['minStock'] as double))
        .toList()
      ..sort((a, b) => ((a['stock'] as double) / (a['minStock'] as double))
          .compareTo((b['stock'] as double) / (b['minStock'] as double)));
    final lowStockRows = lowStock.take(10).map((p) => {
          'id': p['id'],
          'name': p['name'],
          'unit': p['unit'],
          'stock': p['stock'],
          'min_stock': p['minStock'],
          'price': p['price'],
          'sold_30': sold30((p['id'] as String)),
        }).toList();

    final top = _topSales(days: 30, limit: 5);
    final topProfit = List<Map<String, dynamic>>.from(top)
      ..sort((a, b) => (b['profit'] as double).compareTo(a['profit'] as double));

    final slowProducts = _products
        .where((p) =>
            p['isActive'] == true &&
            !active.any((s) =>
                s['productId'] == p['id'] &&
                DateTime.parse(s['saleDate'] as String).isAfter(cutoff)))
        .toList()
      ..sort((a, b) => (b['stock'] as double).compareTo(a['stock'] as double));
    final slowRows = slowProducts.take(5).map((p) => {
          'id': p['id'],
          'name': p['name'],
          'unit': p['unit'],
          'stock': p['stock'],
          'price': p['price'],
          'purchase_price': p['purchasePrice'],
        }).toList();

    final customers = _credits
        .where((c) => (c['remainingAmount'] as double) > 0)
        .toList()
      ..sort((a, b) =>
          (b['remainingAmount'] as double).compareTo(a['remainingAmount'] as double));
    final customerRows = customers.take(5).map((c) => {
          'id': c['id'],
          'customer_name': c['customerName'],
          'customer_surname': c['customerSurname'],
          'customer_phone': c['customerPhone'],
          'remaining_amount': c['remainingAmount'],
        }).toList();

    return {
      'today': summarize(todayStart),
      'month': summarize(monthStart),
      'lastMonth': summarize(lastMonthStart, monthStart),
      'stockValue': stockValue,
      'lowStock': lowStockRows,
      'topProducts': top,
      'topProfitProducts': topProfit,
      'slowProducts': slowRows,
      'topCustomers': customerRows,
    };
  }

  // ---- Credit handlers ----

  static dynamic _handleCredit(String id, String method, Map<String, dynamic>? body) {
    final index = _credits.indexWhere((c) => c['id'] == id);
    if (index == -1) {
      throw ApiException(404, 'Veresiye kaydı bulunamadı', code: 'credit_not_found');
    }
    if (method == 'DELETE') {
      _credits.removeAt(index);
      return {'success': true};
    }
    // PUT: gelen alanlari isle (CreditModel.toJson çıktısı).
    final credit = _credits[index];
    for (final key in [
      'customerName',
      'customerSurname',
      'customerPhone',
      'items',
      'totalAmount',
      'paidAmount',
      'dueDate',
      'status',
      'notes',
      'payments',
    ]) {
      if (body?.containsKey(key) == true) credit[key] = body![key];
    }
    credit['remainingAmount'] =
        (credit['totalAmount'] as double) - (credit['paidAmount'] as double);
    return credit;
  }

  static Map<String, dynamic> _createCredit(Map<String, dynamic>? body) {
    final items = (body?['items'] as List? ?? [])
        .map((e) => e as Map<String, dynamic>)
        .toList();
    final totalAmount = (body?['totalAmount'] ?? 0.0).toDouble();
    final credit = <String, dynamic>{
      'id': '${_nextId++}',
      'customerName': body?['customerName'] ?? '',
      'customerSurname': body?['customerSurname'] ?? '',
      'customerPhone': body?['customerPhone'] ?? '',
      'items': items,
      'totalAmount': totalAmount,
      'paidAmount': 0.0,
      'remainingAmount': totalAmount,
      'createdAt': _iso(_now),
      'dueDate': body?['dueDate'],
      'status': 'active',
      'notes': body?['notes'] ?? '',
      'createdBy': '1',
      'payments': <Map<String, dynamic>>[],
    };
    _credits.add(credit);
    return credit;
  }

  static Map<String, dynamic> _addPayment(String id, Map<String, dynamic>? body) {
    final index = _credits.indexWhere((c) => c['id'] == id);
    if (index == -1) {
      throw ApiException(404, 'Veresiye kaydı bulunamadı', code: 'credit_not_found');
    }
    final credit = _credits[index];
    final amount = (body?['amount'] ?? 0.0).toDouble();
    final payments = (credit['payments'] as List? ?? [])
        .map((e) => e as Map<String, dynamic>)
        .toList();
    payments.add({
      'amount': amount,
      'date': _iso(_now),
      'method': body?['method'] ?? 'cash',
      'notes': body?['notes'] ?? '',
      'receivedBy': '1',
    });
    credit['payments'] = payments;
    credit['paidAmount'] = (credit['paidAmount'] as double) + amount;
    credit['remainingAmount'] =
        (credit['totalAmount'] as double) - (credit['paidAmount'] as double);
    if (credit['remainingAmount'] <= 0) credit['status'] = 'paid';
    return {'success': true};
  }

  // ---- Note handlers ----

  static Map<String, dynamic> _createNote(Map<String, dynamic>? body) {
    final note = <String, dynamic>{
      'id': '${_nextId++}',
      'title': body?['title'] ?? '',
      'content': body?['content'] ?? '',
      'createdAt': _iso(_now),
      'updatedAt': null,
      'colorValue': body?['colorValue'] ?? 0xFF2196F3,
      'createdBy': '1',
      'isActive': true,
      'reminderDateTime': body?['reminderDateTime'],
      'hasReminder': body?['hasReminder'] ?? false,
      'repeatType': body?['repeatType'] ?? 'none',
      'customDays': body?['customDays'],
      'notificationId': body?['notificationId'],
    };
    _notes.add(note);
    return note;
  }

  static dynamic _handleNote(String id, String method, Map<String, dynamic>? body) {
    final index = _notes.indexWhere((n) => n['id'] == id);
    if (index == -1) {
      throw ApiException(404, 'Not bulunamadı', code: 'note_not_found');
    }
    if (method == 'DELETE') {
      _notes.removeAt(index);
      return {'success': true};
    }
    final note = _notes[index];
    for (final key in [
      'title',
      'content',
      'colorValue',
      'reminderDateTime',
      'hasReminder',
      'repeatType',
      'customDays',
      'notificationId',
    ]) {
      if (body?.containsKey(key) == true) note[key] = body![key];
    }
    note['updatedAt'] = _iso(_now);
    return note;
  }

  // ---- Appointment handlers ----

  static Map<String, dynamic> _createAppointment(Map<String, dynamic>? body) {
    final appointment = <String, dynamic>{
      'id': '${_nextId++}',
      'businessId': body?['businessId'] ?? '1',
      'customerName': body?['customerName'] ?? '',
      'customerPhone': body?['customerPhone'] ?? '',
      'customerEmail': body?['customerEmail'],
      'appointmentDate': body?['appointmentDate'] ?? _iso(_now),
      'status': 'pending',
      'notes': body?['notes'],
      'createdAt': _iso(_now),
    };
    _appointments.add(appointment);
    return appointment;
  }

  static Map<String, dynamic>? _findAppointment(String id) {
    final found = _appointments.where((a) => a['id'] == id).toList();
    if (found.isEmpty) {
      throw ApiException(404, 'Randevu bulunamadı', code: 'appointment_not_found');
    }
    return found.first;
  }

  // ---- Public handlers ----

  static List<Map<String, dynamic>> _businessProducts(String businessId) {
    if (businessId == '1') {
      return _products.where((p) => p['isActive'] == true).toList();
    }
    if (businessId == '2') {
      return [
        {
          'id': '51',
          'name': 'İpek Eşarp',
          'brand': 'Moda',
          'barcode': '9000000000051',
          'sku': 'ESP-001',
          'description': 'Pamuklu, desenli',
          'price': 89.0,
          'purchasePrice': 55.0,
          'unit': 'adet',
          'stock': 24,
          'minStock': 5,
          'imageUrls': ['https://picsum.photos/seed/stokyaA/600/600'],
          'category': 'Aksesuar',
          'createdAt': _iso(_now.subtract(const Duration(days: 60))),
          'updatedAt': _iso(_now),
          'createdBy': '2',
          'isActive': true,
          'metadata': null,
        },
        {
          'id': '52',
          'name': 'Deri Cüzdan',
          'brand': 'Moda',
          'barcode': '9000000000052',
          'sku': 'CUZ-002',
          'description': 'Gerçek deri, 8 kartlık',
          'price': 149.0,
          'purchasePrice': 95.0,
          'unit': 'adet',
          'stock': 8,
          'minStock': 3,
          'imageUrls': ['https://picsum.photos/seed/stokyaB/600/600'],
          'category': 'Aksesuar',
          'createdAt': _iso(_now.subtract(const Duration(days: 60))),
          'updatedAt': _iso(_now),
          'createdBy': '2',
          'isActive': true,
          'metadata': null,
        },
      ];
    }
    if (businessId == '3') {
      return [
        {
          'id': '61',
          'name': 'Çelik Dübel 10mm',
          'brand': 'Baufix',
          'barcode': '9000000000061',
          'sku': 'DUB-10',
          'description': 'İçişli, 50\'li paket',
          'price': 18.0,
          'purchasePrice': 11.0,
          'unit': 'paket',
          'stock': 40,
          'minStock': 10,
          'imageUrls': [],
          'category': 'Hırdavat',
          'createdAt': _iso(_now.subtract(const Duration(days: 80))),
          'updatedAt': _iso(_now),
          'createdBy': '3',
          'isActive': true,
          'metadata': null,
        },
        {
          'id': '62',
          'name': 'Elektrik Bant 20m',
          'brand': '3M',
          'barcode': '9000000000062',
          'sku': 'BANT-20',
          'description': 'Siyah, izole',
          'price': 24.0,
          'purchasePrice': 15.0,
          'unit': 'adet',
          'stock': 60,
          'minStock': 15,
          'imageUrls': ['https://picsum.photos/seed/stokyaC/600/600'],
          'category': 'Elektrik',
          'createdAt': _iso(_now.subtract(const Duration(days: 80))),
          'updatedAt': _iso(_now),
          'createdBy': '3',
          'isActive': true,
          'metadata': null,
        },
      ];
    }
    return [];
  }

  // ---- Helpers ----

  static Map<String, dynamic>? _findProduct(String id) {
    final found = _products.where((p) => p['id'] == id).toList();
    return found.isEmpty ? null : found.first;
  }
}
