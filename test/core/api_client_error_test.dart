import 'package:flutter_test/flutter_test.dart';
import 'package:stokya/core/services/api_client.dart';

void main() {
  group('ApiClient.tryParseApiError', () {
    test('2xx yanıt için null döner (hata yok)', () {
      expect(ApiClient.tryParseApiError(200, '{}'), isNull);
      expect(ApiClient.tryParseApiError(204, ''), isNull);
    });

    test('standardize format: { error: { code, message } }', () {
      final e = ApiClient.tryParseApiError(400, '{"error":{"code":"insufficient_stock","message":"Stok yetersiz"}}');
      expect(e, isNotNull);
      expect(e!.statusCode, 400);
      expect(e.code, 'insufficient_stock');
      expect(e.message, 'Stok yetersiz');
    });

    test('eski format: { error: "mesaj" }', () {
      final e = ApiClient.tryParseApiError(401, '{"error":"Yetkilendirme gerekli"}');
      expect(e!.message, 'Yetkilendirme gerekli');
      expect(e.code, isNull);
    });

    test('bozuk JSON olduğunda varsayılan mesajla düşer', () {
      final e = ApiClient.tryParseApiError(500, 'not json at all');
      expect(e!.statusCode, 500);
      expect(e.message, 'İstek başarısız (500)');
      expect(e.code, isNull);
    });

    test('error alanı yoksa varsayılan mesaj kullanılır', () {
      final e = ApiClient.tryParseApiError(404, '{}');
      expect(e!.message, 'İstek başarısız (404)');
    });

    test('fieldErrors içeren standart hata parse edilir', () {
      final e = ApiClient.tryParseApiError(
        400,
        '{"error":{"code":"validation_error","message":"Hata","fieldErrors":{"email":"gerekli"}}}',
      );
      expect(e!.code, 'validation_error');
      expect(e.message, 'Hata');
    });

    test('kod içeren hata ApiException olarak döner', () {
      final e = ApiClient.tryParseApiError(404, '{"error":{"code":"not_found","message":"Bulunamadı"}}');
      expect(e, isA<ApiException>());
      expect(e!.code, 'not_found');
    });
  });
}
