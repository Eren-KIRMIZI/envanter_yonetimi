import 'package:flutter/foundation.dart';

import '../errors/app_exception.dart';

/// Loading / hata durumu boilerplate'ini tek yerde toplar.
/// Provider'lar bu siniftan tureyip [guard] ile islem yapar; ekranlar
/// [isLoading] ve [errorMessage]'i ayni isimlerle okumaya devam eder.
abstract class BaseProvider extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;
  Object? _lastError;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Object? get lastError => _lastError;

  /// [task]'i calistirir.
  /// - Basari: islemin sonucunu dondurur.
  /// - Hata: [_errorMessage]'i doldurur; [rethrowError] verilirse hatayi
  ///   yeniden firlatir (cagiran yakalasin), aksi halde `null` doner.
  /// - Her durumda [_isLoading] kapatilir ve bildirim yapilir.
  Future<T?> guard<T>(
    Future<T> Function() task, {
    bool rethrowError = false,
    String fallback = AppErrors.genericMessage,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _lastError = null;
    notifyListeners();
    try {
      return await task();
    } catch (e) {
      _lastError = e;
      _errorMessage = AppErrors.message(e, fallback: fallback);
      if (rethrowError) rethrow;
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    _lastError = null;
    notifyListeners();
  }

  /// Hata durumunu dolaysizca kaydeder (guard disi akislar icin).
  void setError(Object? error, {String? message}) {
    _lastError = error;
    _errorMessage = message ?? AppErrors.message(error);
    notifyListeners();
  }
}
