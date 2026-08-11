import 'package:shared_preferences/shared_preferences.dart';

import '../../core/providers/base_provider.dart';
import '../../core/services/api_client.dart';
import '../../core/services/mock_api.dart';
import '../../features/auth/services/auth_service.dart';
import '../models/user_model.dart';

class AuthProvider extends BaseProvider {
  static const String _tokenKey = 'auth_token';

  UserModel? _currentUser;
  bool _isRestoring = true;

  // Getters
  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _currentUser?.role == 'admin';
  bool get isEmployee => _currentUser?.role == 'employee';
  bool get isRestoring => _isRestoring;

  // Constructor
  AuthProvider() {
    _restoreSession();
  }

  // Kayitli oturumu geri yukle
  Future<void> _restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_tokenKey);
      if (token == null || token.isEmpty) {
        // Mock mod: sunucu olmadan da app dogrudan dashboard'a acilsin.
        if (ApiClient.mockEnabled) {
          try {
            final session = await AuthService.login(
              email: MockApi.demoEmail,
              password: MockApi.demoPassword,
            );
            await _saveToken(session.token);
            _currentUser = session.user;
          } catch (_) {
            // Demo oturumu kurulamazsa giris ekranina dus.
          }
        }
        _isRestoring = false;
        notifyListeners();
        return;
      }

      ApiClient.setToken(token);
      _currentUser = await AuthService.me();
    } catch (e) {
      ApiClient.setToken(null);
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
    } finally {
      _isRestoring = false;
      notifyListeners();
    }
  }

  Future<void> _saveToken(String? token) async {
    ApiClient.setToken(token);
    final prefs = await SharedPreferences.getInstance();
    if (token == null) {
      await prefs.remove(_tokenKey);
    } else {
      await prefs.setString(_tokenKey, token);
    }
  }

  // Kayıt ol
  Future<bool> registerUser({
    required String email,
    required String password,
    required String name,
    required String businessName,
  }) async {
    final ok = await guard(() async {
      final session = await AuthService.register(
        email: email,
        password: password,
        name: name,
        businessName: businessName,
      );
      await _saveToken(session.token);
      _currentUser = session.user;
      return true;
    }, fallback: 'Kayıt işlemi sırasında hata oluştu');
    return ok ?? false;
  }

  // Email ile giriş
  Future<bool> signInWithEmail(String email, String password) async {
    final ok = await guard(() async {
      final session = await AuthService.login(
        email: email,
        password: password,
      );
      await _saveToken(session.token);
      _currentUser = session.user;
      return true;
    }, fallback: 'Giriş yapılırken hata oluştu');
    return ok ?? false;
  }

  // Çıkış yap
  Future<void> signOut() async {
    try {
      await _saveToken(null);
      _currentUser = null;
      notifyListeners();
    } catch (e) {
      setError(e, message: 'Çıkış yapılırken hata oluştu');
    }
  }

  // Şifre güncelle
  Future<bool> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_currentUser == null) {
      setError('Kullanıcı bulunamadı');
      return false;
    }
    final ok = await guard(() async {
      await AuthService.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      return true;
    }, fallback: 'Şifre güncellenirken hata oluştu');
    return ok ?? false;
  }

  // E-posta değiştir
  Future<bool> updateEmail({
    required String newEmail,
    required String password,
  }) async {
    final ok = await guard(() async {
      _currentUser = await AuthService.changeEmail(
        newEmail: newEmail,
        password: password,
      );
      return true;
    }, fallback: 'E-posta güncellenirken hata oluştu');
    return ok ?? false;
  }

  // Profil bilgilerini güncelle
  Future<bool> updateProfile({
    String? name,
    String? businessName,
    String? phone,
  }) async {
    if (_currentUser == null) {
      setError('Kullanıcı bulunamadı');
      return false;
    }
    if ((name == null || name.isEmpty) && businessName == null && phone == null) {
      setError('Güncellenecek bilgi bulunamadı');
      return false;
    }
    final ok = await guard(() async {
      _currentUser = await AuthService.updateProfile(
        name: name,
        businessName: businessName,
        phone: phone,
      );
      return true;
    }, fallback: 'Profil güncellenirken hata oluştu');
    return ok ?? false;
  }
}
