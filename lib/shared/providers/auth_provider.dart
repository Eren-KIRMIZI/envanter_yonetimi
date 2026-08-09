import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../../core/services/api_client.dart';

class AuthProvider extends ChangeNotifier {
  static const String _tokenKey = 'auth_token';

  UserModel? _currentUser;
  bool _isLoading = false;
  bool _isRestoring = true;
  String? _errorMessage;

  // Getters
  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _currentUser?.role == 'admin';
  bool get isEmployee => _currentUser?.role == 'employee';
  bool get isLoading => _isLoading;
  bool get isRestoring => _isRestoring;
  String? get errorMessage => _errorMessage;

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
        _isRestoring = false;
        notifyListeners();
        return;
      }

      ApiClient.setToken(token);
      final data = await ApiClient.get('/auth/me');
      _currentUser = UserModel.fromJson(data['user']);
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
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final data = await ApiClient.post('/auth/register', {
        'email': email,
        'password': password,
        'name': name,
        'businessName': businessName,
      });

      await _saveToken(data['token']);
      _currentUser = UserModel.fromJson(data['user']);
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Kayıt işlemi sırasında hata oluştu: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Email ile giriş
  Future<bool> signInWithEmail(String email, String password) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final data = await ApiClient.post('/auth/login', {
        'email': email,
        'password': password,
      });

      await _saveToken(data['token']);
      _currentUser = UserModel.fromJson(data['user']);
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Giriş yapılırken hata oluştu: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Çıkış yap
  Future<void> signOut() async {
    try {
      await _saveToken(null);
      _currentUser = null;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Çıkış yapılırken hata oluştu: $e';
      notifyListeners();
    }
  }

  // Hata mesajını temizle
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Şifre güncelle
  Future<bool> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      if (_currentUser == null) {
        _errorMessage = 'Kullanıcı bulunamadı';
        return false;
      }

      await ApiClient.post('/auth/change-password', {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Şifre güncellenirken hata oluştu: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // E-posta değiştir
  Future<bool> updateEmail({
    required String newEmail,
    required String password,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final data = await ApiClient.post('/auth/change-email', {
        'newEmail': newEmail,
        'password': password,
      });

      _currentUser = UserModel.fromJson(data['user']);
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'E-posta güncellenirken hata oluştu: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Profil bilgilerini güncelle
  Future<bool> updateProfile({
    String? name,
    String? businessName,
    String? phone,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      if (_currentUser == null) {
        _errorMessage = 'Kullanıcı bulunamadı';
        return false;
      }

      final body = <String, dynamic>{
        if (name != null && name.isNotEmpty) 'name': name,
        if (businessName != null) 'businessName': businessName,
        if (phone != null) 'phone': phone,
      };

      if (body.isEmpty) {
        _errorMessage = 'Güncellenecek bilgi bulunamadı';
        return false;
      }

      final data = await ApiClient.put('/auth/profile', body);
      _currentUser = UserModel.fromJson(data['user']);
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Profil güncellenirken hata oluştu: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
