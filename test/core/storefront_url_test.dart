import 'package:flutter_test/flutter_test.dart';
import 'package:stokya/core/constants/app_constants.dart';

void main() {
  group('AppConstants.storefrontUrl', () {
    test('business id için vitrin linki üretir', () {
      expect(
        AppConstants.storefrontUrl('42'),
        'https://stokya.com/business/42',
      );
    });

    test('farklı id için aynı format korunur', () {
      expect(
        AppConstants.storefrontUrl('abc-123'),
        'https://stokya.com/business/abc-123',
      );
    });
  });

  group('AppConstants.storefrontBusinessIdFromUri', () {
    test('temiz path formundan id çıkarır', () {
      expect(
        AppConstants.storefrontBusinessIdFromUri(
          Uri.parse('https://stokya.com/business/42'),
        ),
        '42',
      );
    });

    test('hash formundan id çıkarır', () {
      expect(
        AppConstants.storefrontBusinessIdFromUri(
          Uri.parse('https://stokya.com/#/business/abc-123'),
        ),
        'abc-123',
      );
    });

    test('business dışı path için null döner', () {
      expect(
        AppConstants.storefrontBusinessIdFromUri(
          Uri.parse('https://stokya.com/products'),
        ),
        isNull,
      );
    });

    test('eksik id için null döner', () {
      expect(
        AppConstants.storefrontBusinessIdFromUri(
          Uri.parse('https://stokya.com/business'),
        ),
        isNull,
      );
    });

    test('boş uri için null döner', () {
      expect(AppConstants.storefrontBusinessIdFromUri(Uri.parse('')), isNull);
    });
  });
}
