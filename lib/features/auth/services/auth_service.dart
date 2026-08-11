import '../../../core/services/api_client.dart';
import '../../../shared/models/user_model.dart';

/// Kimlik dogrulama ve profil islemleri.
/// Provider'lar bu sinif uzerinden API'ye ulasir; gelen JSON'u modellere cevirir.
class AuthService {
  AuthService._();

  static Future<({UserModel user, String token, String refreshToken})> register({
    required String email,
    required String password,
    required String name,
    required String businessName,
  }) async {
    final data = await ApiClient.post('/auth/register', {
      'email': email,
      'password': password,
      'name': name,
      'businessName': businessName,
    });
    return (
      user: UserModel.fromJson(data['user']),
      token: (data['token'] ?? '').toString(),
      refreshToken: (data['refreshToken'] ?? '').toString(),
    );
  }

  static Future<({UserModel user, String token, String refreshToken})> login({
    required String email,
    required String password,
  }) async {
    final data = await ApiClient.post('/auth/login', {
      'email': email,
      'password': password,
    });
    return (
      user: UserModel.fromJson(data['user']),
      token: (data['token'] ?? '').toString(),
      refreshToken: (data['refreshToken'] ?? '').toString(),
    );
  }

  static Future<UserModel> me() async {
    final data = await ApiClient.get('/auth/me');
    return UserModel.fromJson(data['user']);
  }

  static Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await ApiClient.post('/auth/change-password', {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    });
  }

  static Future<UserModel> changeEmail({
    required String newEmail,
    required String password,
  }) async {
    final data = await ApiClient.post('/auth/change-email', {
      'newEmail': newEmail,
      'password': password,
    });
    return UserModel.fromJson(data['user']);
  }

  static Future<UserModel> updateProfile({
    String? name,
    String? businessName,
    String? phone,
  }) async {
    final body = <String, dynamic>{
      if (name != null && name.isNotEmpty) 'name': name,
      if (businessName != null) 'businessName': businessName,
      if (phone != null) 'phone': phone,
    };
    final data = await ApiClient.put('/auth/profile', body);
    return UserModel.fromJson(data['user']);
  }

  static Future<({UserModel user, String token, String refreshToken})> refresh(String refreshToken) async {
    final data = await ApiClient.post('/auth/refresh', {
      'refreshToken': refreshToken,
    });
    return (
      user: UserModel.fromJson(data['user']),
      token: (data['token'] ?? '').toString(),
      refreshToken: (data['refreshToken'] ?? '').toString(),
    );
  }

  static Future<void> logout(String? refreshToken) async {
    await ApiClient.post('/auth/logout', {
      if (refreshToken != null) 'refreshToken': refreshToken,
    });
  }

  static Future<String?> forgotPassword(String email) async {
    final data = await ApiClient.post('/auth/forgot-password', {
      'email': email,
    });
    // Demo mod: e-posta atmadığımız için kodu UI'a döndüreceğiz
    return data['demoCode']?.toString();
  }

  static Future<void> resetPassword({
    required String code,
    required String newPassword,
  }) async {
    await ApiClient.post('/auth/reset-password', {
      'code': code,
      'newPassword': newPassword,
    });
  }
}
