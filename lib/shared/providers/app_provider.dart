import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_constants.dart';
import '../../core/providers/base_provider.dart';
import '../../core/services/offline_queue_service.dart';

class AppProvider extends BaseProvider {
  int _currentIndex = 0;
  bool _isOnline = true;
  String? _statusMessage;
  int _pendingSyncCount = 0;

  // Getters
  int get currentIndex => _currentIndex;
  bool get isOnline => _isOnline;
  String? get statusMessage => _statusMessage;
  int get pendingSyncCount => _pendingSyncCount;

  // Constructor
  AppProvider() {
    _checkConnectivity();
    _initialSync();
    // Kuyruk degistikce (offline enqueue / flush) sayaci guncel tut.
    OfflineQueueService.pendingNotifier.addListener(_onQueueChanged);
  }

  void _onQueueChanged() {
    _pendingSyncCount = OfflineQueueService.pendingNotifier.value;
    notifyListeners();
  }

  // Bottom navigation index değiştir
  void setCurrentIndex(int index) {
    _currentIndex = index;
    notifyListeners();
  }

  // Internet bağlantısını kontrol et
  void _checkConnectivity() {
    Connectivity().onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) {
      bool wasOnline = _isOnline;
      _isOnline =
          results.isNotEmpty && results.first != ConnectivityResult.none;

      if (!wasOnline && _isOnline) {
        _statusMessage =
            'İnternet bağlantısı yeniden kuruldu. Veriler senkronize ediliyor...';
        _syncOfflineData();
      } else if (wasOnline && !_isOnline) {
        _statusMessage =
            'İnternet bağlantısı kesildi. Offline modda çalışıyorsunuz.';
      }

      notifyListeners();
    });
  }

  // Ayarlardaki "Offline Senkronizasyon" tercihi; kapalıysa kuyruk oynatılmaz.
  Future<bool> _isOfflineSyncEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(AppConstants.offlineSyncKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  // Uygulama açılışında çevrimiçiyse bekleyen offline işlemleri senkronize et
  Future<void> _initialSync() async {
    try {
      final results = await Connectivity().checkConnectivity();
      final online =
          results.isNotEmpty && results.first != ConnectivityResult.none;
      if (!online) return;
      if (!await _isOfflineSyncEnabled()) return;
      _pendingSyncCount = await OfflineQueueService.pendingCount();
      if (_pendingSyncCount == 0) return;
      _statusMessage =
          '$_pendingSyncCount bekleyen işlem senkronize ediliyor...';
      notifyListeners();
      await _syncOfflineData();
    } catch (_) {
      // Sessiz geç; kullanıcı çevrimiçi olduğunda yeniden dene
    }
  }

  // Offline verileri gerçek kuyruktan senkronize et
  Future<void> _syncOfflineData() async {
    if (!await _isOfflineSyncEnabled()) {
      _statusMessage = null;
      notifyListeners();
      return;
    }
    final result = await guard(
      () async {
        await OfflineQueueService.flush();
        _pendingSyncCount = await OfflineQueueService.pendingCount();
        return _pendingSyncCount;
      },
      fallback: 'Senkronizasyon tamamlanamadı',
    );

    _statusMessage = errorMessage != null
        ? errorMessage
        : (result == null || result == 0)
            ? 'Veriler başarıyla senkronize edildi.'
            : 'Senkronizasyon tamamlanamadı. $result işlem bekliyor.';
    notifyListeners();

    // Mesajı 3 saniye sonra temizle
    Future.delayed(const Duration(seconds: 3), () {
      _statusMessage = null;
      notifyListeners();
    });
  }

  // Status mesajını temizle
  void clearStatusMessage() {
    _statusMessage = null;
    notifyListeners();
  }

  // Manuel senkronizasyon (ör. ayarlardan "Offline Senkronizasyon" açılınca)
  Future<void> syncNow() => _syncOfflineData();
}
