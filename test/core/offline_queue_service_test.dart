import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stokya/core/errors/app_exception.dart';
import 'package:stokya/core/services/offline_queue_service.dart';

/// Test taşıyıcısı: gönderilen işlemleri toplar, hata davranışını taklit eder.
class FakeTransport {
  final List<OfflineOperation> sent = [];
  Future<void> Function(OfflineOperation op)? onSend;

  Future<void> call(OfflineOperation op) async {
    sent.add(op);
    final handler = onSend;
    if (handler != null) await handler(op);
  }

  /// Belirli sayıdaki işlem başarılı, sonraki başarısız (kesinti senaryosu).
  void failAfter(int succeedCount, Object error) {
    var n = 0;
    onSend = (op) async {
      n++;
      if (n > succeedCount) throw error;
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    OfflineQueueService.debugTransport = null;
  });

  tearDown(() {
    OfflineQueueService.debugTransport = null;
  });

  group('OfflineOperation', () {
    test('toJson/fromJson cevrimi korunur', () {
      final op = OfflineOperation(
        id: 'op-1',
        method: 'POST',
        path: '/api/sales',
        body: {'name': 'Ali'},
        createdAt: DateTime.parse('2026-01-01T10:00:00.000Z'),
      );

      final decoded = OfflineOperation.fromJson(op.toJson());

      expect(decoded.id, 'op-1');
      expect(decoded.method, 'POST');
      expect(decoded.path, '/api/sales');
      expect(decoded.body, {'name': 'Ali'});
      expect(decoded.createdAt, op.createdAt);
    });

    test('body null olabilir', () {
      final op = OfflineOperation.fromJson(const {
        'id': 'op-2',
        'method': 'DELETE',
        'path': '/api/products/1',
        'body': null,
        'createdAt': '2026-01-01T10:00:00.000Z',
      });
      expect(op.body, isNull);
    });

    test('bozuk createdAt fallback olarak su an kullanilir', () {
      final op = OfflineOperation.fromJson(const {
        'id': 'op-3',
        'method': 'POST',
        'path': '/x',
        'createdAt': 'bozuk-tarih',
      });
      expect(op.createdAt.isAfter(DateTime(2020)), isTrue);
      expect(op.createdAt.isAfter(DateTime.now()), isFalse);
    });
  });

  group('kuyruga ekleme (dedup)', () {
    test('enqueue sonrasi pendingCount artar', () async {
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'a': 1});
      await OfflineQueueService.enqueue(method: 'PUT', path: '/api/products/1');
      expect(await OfflineQueueService.pendingCount(), 2);
    });

    test('pendingNotifier enqueue ve flush ile guncellenir', () async {
      OfflineQueueService.pendingNotifier.value = 0;
      expect(OfflineQueueService.pendingNotifier.value, 0);

      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'a': 1});
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'a': 2});
      expect(OfflineQueueService.pendingNotifier.value, 2);

      final transport = FakeTransport();
      OfflineQueueService.debugTransport = transport.call;
      await OfflineQueueService.flush();
      expect(OfflineQueueService.pendingNotifier.value, 0);
    });

    test('aynı mutation iki kez enqueue edilirse ikincisi eklenmez', () async {
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'productId': 5, 'quantity': 2});
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'productId': 5, 'quantity': 2});
      expect(await OfflineQueueService.pendingCount(), 1, reason: 'çift dokunuş tek işlem');
    });

    test('aynı path farklı gövde iki ayrı işlemdir', () async {
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'quantity': 2});
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'quantity': 3});
      expect(await OfflineQueueService.pendingCount(), 2);
    });

    test('newOperationId benzersiz ve boş değildir', () {
      final a = OfflineQueueService.newOperationId();
      final b = OfflineQueueService.newOperationId();
      expect(a, isNotEmpty);
      expect(b, isNotEmpty);
      expect(a, isNot(b));
    });

    test('gövdedeki clientOpId işlem kimliği olarak korunur, gövde temiz kalır', () async {
      final transport = FakeTransport();
      OfflineQueueService.debugTransport = transport.call;

      await OfflineQueueService.enqueue(
        method: 'POST',
        path: '/api/sales',
        body: {'quantity': 2, 'clientOpId': 'op-from-online'},
      );

      final ops = await OfflineQueueService.pending();
      expect(ops.single.id, 'op-from-online',
          reason: 'online denemenin anahtari retryda da korunur');
      expect(ops.single.body, {'quantity': 2},
          reason: 'kalıcı gövde clientOpId içermez');

      await OfflineQueueService.flush();
      expect(transport.sent.single.requestBody,
          {'quantity': 2, 'clientOpId': 'op-from-online'});
    });

    test('aynı clientOpId iki kez enqueue edilirse ikincisi eklenmez', () async {
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales',
          body: {'quantity': 2, 'clientOpId': 'op-x'});
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales',
          body: {'quantity': 2, 'clientOpId': 'op-x'});
      expect(await OfflineQueueService.pendingCount(), 1);
    });

    test('farklı clientOpId aynı içerik ayrı işlemdir', () async {
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales',
          body: {'quantity': 2, 'clientOpId': 'op-1'});
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales',
          body: {'quantity': 2, 'clientOpId': 'op-2'});
      expect(await OfflineQueueService.pendingCount(), 2);
    });

    test('kuyruk kalici olarak saklanir (prefs icinde)', () async {
      await OfflineQueueService.enqueue(method: 'DELETE', path: '/api/x/1');
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('offline_queue');
      expect(raw, isNotNull);
      expect(raw, contains('"method":"DELETE"'));
    });
  });

  group('flush davranisi', () {
    test('2xx: işlemler sırayla gönderilir ve kuyruktan düşer', () async {
      final transport = FakeTransport();
      OfflineQueueService.debugTransport = transport.call;
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'quantity': 2});
      await OfflineQueueService.enqueue(
          method: 'DELETE', path: '/api/products/9');

      await OfflineQueueService.flush();

      expect(transport.sent.map((o) => o.path),
          ['/api/sales', '/api/products/9']);
      expect(await OfflineQueueService.pendingCount(), 0);
    });

    test('gönderilen gövde idempotency icin sabit clientOpId tasir', () async {
      final transport = FakeTransport();
      OfflineQueueService.debugTransport = transport.call;
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'quantity': 2});

      await OfflineQueueService.flush();
      final op = transport.sent.single;
      expect(op.requestBody!['clientOpId'], op.id, reason: 'retry aynı anahtarı taşır');
      expect(op.body!['clientOpId'], isNull, reason: 'kalıcı gövde temiz kalır');
    });

    test('4xx (ör. yetersiz stok): kalıcı hata işlemi düşürür ama akışı durdurmaz', () async {
      final transport = FakeTransport()
        ..onSend = (op) async {
          throw ApiException(400, 'Stok yetersiz', code: 'insufficient_stock');
        };
      OfflineQueueService.debugTransport = transport.call;
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'quantity': 99});
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/notes', body: {'title': 'x'});

      await OfflineQueueService.flush();

      expect(transport.sent.length, 2, reason: 'ilk 400 akışı kesmedi, ikisi de denendi');
      expect(await OfflineQueueService.pendingCount(), 0,
          reason: 'kalıcı 400 işlemler kuyruktan düşer');
    });

    test('4xx tek başına: işlem düşer, diğer kuyruk korunur', () async {
      final transport = FakeTransport()
        ..onSend = (op) async {
          if (op.path.contains('/api/sales')) {
            throw ApiException(400, 'Stok yetersiz', code: 'insufficient_stock');
          }
          throw ApiException(500, 'Sunucu hatası');
        };
      OfflineQueueService.debugTransport = transport.call;
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'quantity': 99});
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/notes', body: {'title': 'x'});

      await OfflineQueueService.flush();

      final list = await OfflineQueueService.pending();
      expect(list.length, 1, reason: 'satış 400 ile düştü, not 500 ile kaldı');
      expect(list.single.path, '/api/notes');
    });

    test('401 (token expire): işlem kuyrukta kalır, akış durur', () async {
      final transport = FakeTransport()
        ..onSend = (op) async {
          throw ApiException(401, 'Geçersiz token');
        };
      OfflineQueueService.debugTransport = transport.call;
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'quantity': 2});
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'quantity': 3});

      await OfflineQueueService.flush();
      expect(await OfflineQueueService.pendingCount(), 2, reason: 'token sorunu tüm kuyruğu korur');
    });

    test('500: sunucu hatasında işlem kuyrukta kalır, akış durur', () async {
      final transport = FakeTransport()
        ..onSend = (op) async {
          throw ApiException(500, 'Sunucu hatası');
        };
      OfflineQueueService.debugTransport = transport.call;
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'quantity': 2});

      await OfflineQueueService.flush();
      expect(await OfflineQueueService.pendingCount(), 1);
    });

    test('ağ hatası (internet koptu): işlem kuyrukta kalır', () async {
      final transport = FakeTransport()
        ..onSend = (op) async {
          throw Exception('Connection refused');
        };
      OfflineQueueService.debugTransport = transport.call;
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'quantity': 2});

      await OfflineQueueService.flush();
      expect(await OfflineQueueService.pendingCount(), 1);
    });

    test('sync sırasında uygulama kapandı: gönderilmeyen işlem kalıcı kalır, açılışta oynar', () async {
      final transport = FakeTransport();
      OfflineQueueService.debugTransport = transport.call;
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'quantity': 2});
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'quantity': 3});

      // Kesinti: ilk işlem gider, ikincisi giderken ağ kopar (uygulama kapanır).
      transport.failAfter(1, Exception('socket closed'));
      await OfflineQueueService.flush();
      expect(transport.sent.length, 2, reason: 'ikisi de denendi, ikincisi düştü');
      expect(await OfflineQueueService.pendingCount(), 1, reason: 'başarısız işlem kuyrukta');
      expect((await OfflineQueueService.pending()).single.body, {'quantity': 3});

      // "Yeni açılış": bağlantı düzeldi, kalan oynatılır.
      transport.onSend = null;
      await OfflineQueueService.flush();
      expect(transport.sent.length, 3, reason: 'kalan da gönderildi');
      expect(await OfflineQueueService.pendingCount(), 0);
    });

    test('internet gidip geliyor: başarısız flush sonra başarılı flush tamamlar', () async {
      final transport = FakeTransport();
      OfflineQueueService.debugTransport = transport.call;
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'quantity': 2});

      transport.onSend = (op) async => throw Exception('offline');
      await OfflineQueueService.flush();
      expect(await OfflineQueueService.pendingCount(), 1);

      transport.onSend = null; // çevrimiçi
      await OfflineQueueService.flush();
      expect(await OfflineQueueService.pendingCount(), 0);
      expect(transport.sent.length, 2, reason: 'ilk deneme + başarılı deneme');
    });

    test('token yenilendikten sonra kuyruk oynar', () async {
      final transport = FakeTransport();
      OfflineQueueService.debugTransport = transport.call;
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'quantity': 2});

      transport.onSend = (op) async => throw ApiException(401, 'expired');
      await OfflineQueueService.flush();
      expect(await OfflineQueueService.pendingCount(), 1);

      transport.onSend = null; // yeni token alındı
      await OfflineQueueService.flush();
      expect(await OfflineQueueService.pendingCount(), 0);
    });

    test('eşzamanlı flush çağrıları çakışmaz (yalnızca biri oynar)', () async {
      final transport = FakeTransport();
      OfflineQueueService.debugTransport = transport.call;
      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'quantity': 2});

      await Future.wait([OfflineQueueService.flush(), OfflineQueueService.flush()]);
      expect(await OfflineQueueService.pendingCount(), 0);
      expect(transport.sent.length, 1, reason: 'çift flush aynı işlemi iki kez göndermez');
    });
  });
}
