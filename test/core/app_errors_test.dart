import 'package:flutter_test/flutter_test.dart';
import 'package:stokya/core/errors/app_exception.dart';

void main() {
  group('AppErrors.message', () {
    test('AppException mesajini oldugu gibi dondurur', () {
      final err = ApiException(500, 'Sunucu hatasi');
      expect(AppErrors.message(err), 'Sunucu hatasi');
    });

    test('NetworkException mesajini dondurur', () {
      const err = NetworkException('Baglanti kurulamadi');
      expect(AppErrors.message(err), 'Baglanti kurulamadi');
    });

    test('bos AppException mesaji fallback dondurur', () {
      final err = ApiException(400, '   ');
      expect(AppErrors.message(err), AppErrors.genericMessage);
    });

    test('String deger oldugu gibi dondurulur', () {
      expect(AppErrors.message('kayit yok'), 'kayit yok');
    });

    test('bos/whitespace string fallback dondurur', () {
      expect(AppErrors.message('   '), AppErrors.genericMessage);
    });

    test('bilinmeyen hata tipi fallback dondurur', () {
      expect(AppErrors.message(StateError('x')), AppErrors.genericMessage);
    });

    test('null fallback dondurur', () {
      expect(AppErrors.message(null), AppErrors.genericMessage);
    });

    test('ozel fallback degeri kullanilir', () {
      expect(AppErrors.message(StateError('x'), fallback: 'ozel mesaj'),
          'ozel mesaj');
    });
  });
}
