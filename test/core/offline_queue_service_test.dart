import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stokya/core/services/offline_queue_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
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

  group('OfflineQueueService', () {
    test('enqueue sonrasi pendingCount artar', () async {
      expect(await OfflineQueueService.pendingCount(), 0);

      await OfflineQueueService.enqueue(
          method: 'POST', path: '/api/sales', body: {'a': 1});
      await OfflineQueueService.enqueue(method: 'PUT', path: '/api/products/1');

      expect(await OfflineQueueService.pendingCount(), 2);
    });

    test('kuyruk kalici olarak saklanir (prefs icinde)', () async {
      await OfflineQueueService.enqueue(method: 'DELETE', path: '/api/x/1');
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('offline_queue');
      expect(raw, isNotNull);
      expect(raw, contains('"method":"DELETE"'));
    });

    test('taninmayan method flush sonrasinda kuyrukta kalir', () async {
      await OfflineQueueService.enqueue(method: 'PATCH', path: '/api/y');
      await OfflineQueueService.flush();
      expect(await OfflineQueueService.pendingCount(), 1);
    });
  });
}
