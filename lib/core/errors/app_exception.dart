// Uygulama geneli hata siniflari ve hata mesaji yardimcisi.
// Sunucu ile ilgili hatalar [ApiException], bağlanti hatalari [NetworkException]
// altinda toplanir; [AppErrors.message] kullaniciya gosterilecek tutarli metni uretir.

/// Tum uygulama hatalarinin tabani.
class AppException implements Exception {
  final String message;
  const AppException(this.message);

  @override
  String toString() => message;
}

/// Sunucudan donen HTTP hatalari (durum kodu ve standardize `code` ile).
class ApiException extends AppException {
  final int statusCode;
  final String? code;
  ApiException(this.statusCode, String message, {this.code}) : super(message);
}

/// Ağ/bağlanti kaynakli hatalar.
class NetworkException extends AppException {
  const NetworkException(super.message);
}

/// Bağlanti kurulamadiginda islem offline kuyruga alindiginda firlatilir.
class OfflineQueueException extends NetworkException {
  const OfflineQueueException(super.message);
}

/// Beklenmeyen/genel hata; istege bagli orijinal nedeni tasir.
class AppInternalException extends AppException {
  final Object? cause;
  const AppInternalException(super.message, {this.cause});
}

/// Kullaniciya gosterilecek hatayi tutarli sekilde uretir.
class AppErrors {
  const AppErrors._();

  static const String genericMessage = 'Beklenmeyen bir hata oluştu';

  static String message(
    Object? error, {
    String fallback = genericMessage,
  }) {
    if (error is AppException) {
      final m = error.message.trim();
      return m.isEmpty ? fallback : m;
    }
    if (error is String && error.trim().isNotEmpty) return error;
    return fallback;
  }
}
