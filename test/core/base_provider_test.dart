import 'package:flutter_test/flutter_test.dart';
import 'package:stokya/core/errors/app_exception.dart';
import 'package:stokya/core/providers/base_provider.dart';

class _TestProvider extends BaseProvider {
  Future<String?> success() => guard(() async => 'ok');

  Future<String?> apiFailure({bool rethrowError = false}) =>
      guard(() async => throw ApiException(500, 'Sunucu hatasi'),
          rethrowError: rethrowError);

  Future<String?> networkFailure() =>
      guard(() async => throw const NetworkException('Baglanti hatasi'));

  Future<String?> plainFailure({String fallback = 'varsayilan hata'}) =>
      guard(() async => throw StateError('dart hatasi'), fallback: fallback);
}

void main() {
  late _TestProvider provider;

  setUp(() {
    provider = _TestProvider();
  });

  group('guard', () {
    test('basarili islem sonucu dondurur, hata kurmaz', () async {
      final result = await provider.success();
      expect(result, 'ok');
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
      expect(provider.lastError, isNull);
    });

    test('islem sirasinda isLoading true olur', () async {
      final states = <bool>[];
      provider.addListener(() => states.add(provider.isLoading));
      await provider.success();
      expect(states, contains(true));
    });

    test('ApiException yakalanir, errorMessage dolar, null doner', () async {
      final result = await provider.apiFailure();
      expect(result, isNull);
      expect(provider.errorMessage, 'Sunucu hatasi');
      expect(provider.lastError, isA<ApiException>());
      expect(provider.isLoading, isFalse);
    });

    test('rethrowError verilirse hata yeniden firlatilir', () async {
      await expectLater(
          provider.apiFailure(rethrowError: true), throwsA(isA<ApiException>()));
      expect(provider.errorMessage, 'Sunucu hatasi');
    });

    test('NetworkException mesaji kullaniciya gecer', () async {
      await provider.networkFailure();
      expect(provider.errorMessage, 'Baglanti hatasi');
    });

    test('bilinmeyen hata fallback mesajla yansir', () async {
      final result = await provider.plainFailure();
      expect(result, isNull);
      expect(provider.errorMessage, 'varsayilan hata');
    });
  });

  group('clearError', () {
    test('hata mesajini ve son hatayi temizler', () async {
      await provider.apiFailure();
      expect(provider.errorMessage, isNotNull);
      provider.clearError();
      expect(provider.errorMessage, isNull);
      expect(provider.lastError, isNull);
    });
  });

  group('setError', () {
    test('verilen hatayi kaydeder', () {
      provider.setError(ApiException(404, 'Bulunamadi'));
      expect(provider.errorMessage, 'Bulunamadi');
      expect(provider.lastError, isA<ApiException>());
    });

    test('mesaj parametresi verilirse onu kullanir', () {
      provider.setError(StateError('x'), message: 'ozel mesaj');
      expect(provider.errorMessage, 'ozel mesaj');
    });
  });
}
