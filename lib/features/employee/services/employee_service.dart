import 'package:stokya/core/services/api_client.dart';
import 'package:stokya/shared/models/user_model.dart';

class EmployeeService {
  final ApiClient _apiClient = ApiClient();

  // Tüm çalışanları getir
  Future<List<UserModel>> getEmployees() async {
    try {
      final response = await _apiClient.get('/employees');
      return (response.data as List)
          .map((json) => UserModel.fromJson(json))
          .toList();
    } catch (e) {
      rethrow;
    }
  }

  // Yeni çalışan ekle
  Future<UserModel> createEmployee({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _apiClient.post(
        '/employees',
        data: {
          'name': name,
          'email': email,
          'password': password,
        },
      );
      return UserModel.fromJson(response.data);
    } catch (e) {
      rethrow;
    }
  }

  // Çalışan bilgilerini güncelle
  Future<UserModel> updateEmployee(
    String id, {
    String? name,
    String? email,
    bool? isActive,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (name != null) data['name'] = name;
      if (email != null) data['email'] = email;
      if (isActive != null) data['isActive'] = isActive;

      final response = await _apiClient.put(
        '/employees/$id',
        data: data,
      );
      return UserModel.fromJson(response.data);
    } catch (e) {
      rethrow;
    }
  }

  // Çalışan şifresini sıfırla
  Future<void> resetEmployeePassword(String id, String newPassword) async {
    try {
      await _apiClient.post(
        '/employees/$id/reset-password',
        data: {'newPassword': newPassword},
      );
    } catch (e) {
      rethrow;
    }
  }

  // Çalışanı sil
  Future<void> deleteEmployee(String id) async {
    try {
      await _apiClient.delete('/employees/$id');
    } catch (e) {
      rethrow;
    }
  }
}
