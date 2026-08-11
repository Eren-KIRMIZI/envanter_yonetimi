import 'package:flutter_test/flutter_test.dart';

import 'package:stokya/core/errors/app_exception.dart';
import 'package:stokya/core/services/mock_api.dart';
import 'package:stokya/shared/models/appointment_model.dart';
import 'package:stokya/shared/models/credit_model.dart';
import 'package:stokya/shared/models/note_model.dart';
import 'package:stokya/shared/models/product_model.dart';
import 'package:stokya/shared/models/sales_model.dart';
import 'package:stokya/shared/models/user_model.dart';

void main() {
  setUp(MockApi.reset);

  dynamic get(String path) => MockApi.handle('GET', path, null);
  dynamic post(String path, [Map<String, dynamic>? body]) =>
      MockApi.handle('POST', path, body);
  dynamic put(String path, [Map<String, dynamic>? body]) =>
      MockApi.handle('PUT', path, body);
  dynamic delete(String path) => MockApi.handle('DELETE', path, null);

  group('auth', () {
    test('login demo kullanici ve token doner', () {
      final data = post('/auth/login', {
        'email': MockApi.demoEmail,
        'password': MockApi.demoPassword,
      }) as Map<String, dynamic>;

      expect(data['token'], isNotEmpty);
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      expect(user.email, MockApi.demoEmail);
      expect(user.businessName, isNotEmpty);
    });

    test('me ve profil guncelleme calisir', () {
      final me = get('/auth/me') as Map<String, dynamic>;
      expect(UserModel.fromJson(me['user'] as Map<String, dynamic>).id, '1');

      final updated = put('/auth/profile', {
        'name': 'Yeni İsim',
        'businessName': 'Yeni Market',
      }) as Map<String, dynamic>;
      final user = UserModel.fromJson(updated['user'] as Map<String, dynamic>);
      expect(user.name, 'Yeni İsim');
      expect(user.businessName, 'Yeni Market');
    });
  });

  group('urunler', () {
    test('liste ProductModel olarak parse edilir ve kategoriler dolu', () {
      final list = (get('/products') as List)
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList();

      expect(list.length, greaterThanOrEqualTo(10));
      final categories = list.map((p) => p.category).toSet();
      expect(categories.length, greaterThanOrEqualTo(6));
      expect(list.every((p) => p.name.isNotEmpty), isTrue);
    });

    test('dusuk stok urunler summary icinde doner', () {
      final summary = get('/dashboard/summary') as Map<String, dynamic>;
      final lowStock = summary['lowStock'] as List;
      expect(lowStock, isNotEmpty);
    });

    test('satis olusturmak stoku dusurur, iade geri yukler', () {
      final summary = get('/dashboard/summary') as Map<String, dynamic>;
      final lowStock = (summary['lowStock'] as List).cast<Map<String, dynamic>>();
      final productId = lowStock
          .firstWhere((row) => (row['stock'] as num).toDouble() > 0)['id']
          .toString();
      final product = (get('/products') as List)
          .cast<Map<String, dynamic>>()
          .firstWhere((p) => p['id'] == productId);
      final before = (product['stock'] as num).toDouble();
      expect(before, greaterThan(0));

      final sale = post('/sales', {
        'productId': productId,
        'productName': product['name'],
        'quantity': 1,
        'unitPrice': product['price'],
      }) as Map<String, dynamic>;

      final afterCreate = ((get('/products') as List)
              .cast<Map<String, dynamic>>()
              .firstWhere((p) => p['id'] == productId))['stock'] as num;
      expect(afterCreate.toDouble(), before - 1);

      post('/sales/${sale['id']}/refund', {'reason': 'Test iadesi'});
      final afterRefund = ((get('/products') as List)
              .cast<Map<String, dynamic>>()
              .firstWhere((p) => p['id'] == productId))['stock'] as num;
      expect(afterRefund.toDouble(), before);
    });

    test('stok yetmezse insufficient_stock hatasi firlar', () {
      final list = (get('/products') as List).cast<Map<String, dynamic>>();
      final lowProduct =
          list.firstWhere((p) => (p['stock'] as num).toDouble() <= 1);

      expect(
        () => post('/sales', {
          'productId': lowProduct['id'],
          'productName': lowProduct['name'],
          'quantity': 999,
          'unitPrice': lowProduct['price'],
        }),
        throwsA(isA<ApiException>().having(
          (e) => e.code,
          'code',
          'insufficient_stock',
        )),
      );
    });

    test('stok hareketleri olusturulur', () {
      final movements = get('/products/1/movements') as List;
      expect(movements, isNotEmpty);
      final first = movements.first as Map<String, dynamic>;
      expect(first.containsKey('date'), isTrue);
      expect(first.containsKey('type'), isTrue);
    });
  });

  group('satislar', () {
    test('liste SalesModel olarak parse edilir, en yeni once', () {
      final list = (get('/sales') as List)
          .map((e) => SalesModel.fromJson(e as Map<String, dynamic>))
          .toList();
      expect(list, isNotEmpty);
      final dates = list.map((s) => s.saleDate).toList();
      for (var i = 0; i < dates.length - 1; i++) {
        expect(dates[i].isBefore(dates[i + 1]), isFalse);
      }
    });

    test('daily son N gun icin satir doner', () {
      final daily = (get('/sales/daily?days=7') as List)
          .cast<Map<String, dynamic>>();
      expect(daily.length, 7);
      expect(daily.first.containsKey('day'), isTrue);
      expect(daily.first.containsKey('total'), isTrue);
    });

    test('top urunler quantity ile siralanir', () {
      final top = (get('/sales/top?days=30&limit=5') as List)
          .cast<Map<String, dynamic>>();
      expect(top.length, lessThanOrEqualTo(5));
      for (var i = 0; i < top.length - 1; i++) {
        expect(
          (top[i]['quantity'] as num).toDouble(),
          greaterThanOrEqualTo((top[i + 1]['quantity'] as num).toDouble()),
        );
      }
    });

    test('urun satis istatistikleri weekly/monthly/yearly doner', () {
      final stats = get('/sales/product/1/stats') as Map<String, dynamic>;
      expect(stats.keys, containsAll(['weekly', 'monthly', 'yearly']));
      final weekly = stats['weekly'] as Map<String, dynamic>;
      expect(weekly.keys, containsAll(['count', 'quantity', 'amount', 'profit']));
    });
  });

  group('dashboard', () {
    test('summary dogru sekillerde dolu doner', () {
      final summary = get('/dashboard/summary') as Map<String, dynamic>;

      for (final key in ['today', 'month', 'lastMonth']) {
        final block = summary[key] as Map<String, dynamic>;
        expect(block.keys, containsAll(['amount', 'count', 'profit']));
      }
      expect(summary['stockValue'], isA<num>());
      expect((summary['today'] as Map)['count'], greaterThan(0));

      for (final key in ['lowStock', 'topProducts', 'topProfitProducts']) {
        expect(summary[key], isA<List>());
      }

      final lowStock = (summary['lowStock'] as List).cast<Map<String, dynamic>>();
      expect(lowStock.first.keys, contains('name'));
      expect(lowStock.first.keys, contains('stock'));
      expect(lowStock.first.keys, contains('min_stock'));
      expect(lowStock.first.keys, contains('sold_30'));

      final top = (summary['topProducts'] as List).cast<Map<String, dynamic>>();
      expect(top.first.keys, contains('product_name'));
      expect(top.first.keys, contains('quantity'));
      expect(top.first.keys, contains('total'));
    });
  });

  group('veresiye', () {
    test('liste CreditModel olarak parse edilir, kalan tutarlar dogru', () {
      final list = (get('/credits') as List)
          .map((e) => CreditModel.fromJson(e as Map<String, dynamic>))
          .toList();

      expect(list, isNotEmpty);
      final withRemaining = list.where((c) => c.remainingAmount > 0).toList();
      expect(withRemaining, isNotEmpty);
      for (final c in list) {
        expect(c.remainingAmount, closeTo(c.totalAmount - c.paidAmount, 0.001));
      }
    });

    test('odeme eklemek kalan tutari dusurur', () {
      final credit = (get('/credits') as List).cast<Map<String, dynamic>>().first;
      final before = (credit['remainingAmount'] as num).toDouble();

      post('/credits/${credit['id']}/payments', {
        'amount': 100,
        'method': 'cash',
      });

      final after = ((get('/credits') as List)
              .cast<Map<String, dynamic>>()
              .firstWhere((c) => c['id'] == credit['id']))['remainingAmount']
          as num;
      expect(after.toDouble(), before - 100);
    });

    test('yeni veresiye olusturulur', () {
      final created = post('/credits', {
        'customerName': 'Deniz',
        'customerSurname': 'Kara',
        'customerPhone': '0500 000 00 00',
        'items': <Map<String, dynamic>>[],
        'totalAmount': 250,
        'dueDate': DateTime.now().add(const Duration(days: 7)).toIso8601String(),
      }) as Map<String, dynamic>;

      expect(created['id'], isNotEmpty);
      expect(created['remainingAmount'], 250);
    });
  });

  group('notlar', () {
    test('liste NoteModel olarak parse edilir', () {
      final list = (get('/notes') as List)
          .map((e) => NoteModel.fromJson(e as Map<String, dynamic>))
          .toList();
      expect(list, isNotEmpty);
      expect(list.any((n) => n.hasReminder), isTrue);
    });

    test('not olusturma ve silme calisir', () {
      final note = post('/notes', {
        'title': 'Test notu',
        'content': 'İçerik',
        'colorValue': 0xFF2196F3,
        'hasReminder': false,
      }) as Map<String, dynamic>;
      expect(note['id'], isNotEmpty);

      delete('/notes/${note['id']}');
      final ids =
          (get('/notes') as List).map((n) => (n as Map)['id']).toList();
      expect(ids, isNot(contains(note['id'])));
    });
  });

  group('randevular', () {
    test('liste AppointmentModel olarak parse edilir', () {
      final list = (get('/appointments') as List)
          .map((e) => AppointmentModel.fromJson(e as Map<String, dynamic>))
          .toList();
      expect(list, isNotEmpty);
      expect(list.any((a) => a.isPending), isTrue);
    });

    test('durum guncelleme calisir', () {
      final list = (get('/appointments') as List).cast<Map<String, dynamic>>();
      final id = list.first['id'].toString();

      put('/appointments/$id/status', {'status': 'completed'});

      final updated = (get('/appointments') as List)
          .cast<Map<String, dynamic>>()
          .firstWhere((a) => a['id'] == id);
      expect(updated['status'], 'completed');
    });
  });

  group('favoriler', () {
    test('ekleme ve cikarma calisir', () {
      final initial = (get('/favorites') as List).cast<String>();
      final target = '9';

      post('/favorites/$target');
      expect((get('/favorites') as List).cast<String>(), contains(target));
      expect(initial, isNot(contains(target)));

      delete('/favorites/$target');
      expect((get('/favorites') as List).cast<String>(), isNot(contains(target)));
    });
  });

  group('vitrin', () {
    test('public products ve businesses parse edilir', () {
      final products = (get('/public/products') as List)
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList();
      expect(products, isNotEmpty);

      final businesses = (get('/public/businesses') as List)
          .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
          .toList();
      expect(businesses.length, greaterThanOrEqualTo(2));
      expect(businesses.every((b) => b.businessName != null), isTrue);
    });

    test('isletme urunleri ve tekil isletme doner', () {
      final business = get('/public/businesses/2') as Map<String, dynamic>;
      expect(UserModel.fromJson(business).businessName, isNotEmpty);

      final products = (get('/public/businesses/2/products') as List)
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList();
      expect(products, isNotEmpty);
    });
  });
}
