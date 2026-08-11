import 'package:stokya/core/services/api_client.dart';
import 'package:stokya/shared/models/user_model.dart';

class EmployeeService {
  // Tüm çalışanları getir
  Future<List<UserModel>> getEmployees() async {
    final response = await ApiClient.get('/employees');
    return (response as List)
        .map((json) => UserModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  // Yeni çalışan ekle
  Future<UserModel> createEmployee({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await ApiClient.post('/employees', {
      'name': name,
      'email': email,
      'password': password,
    });
    return UserModel.fromJson(response as Map<String, dynamic>);
  }

  // Çalışan bilgilerini güncelle
  Future<UserModel> updateEmployee(
    String id, {
    String? name,
    String? email,
    bool? isActive,
  }) async {
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name;
    if (email != null) data['email'] = email;
    if (isActive != null) data['isActive'] = isActive;

    final response = await ApiClient.put('/employees/$id', data);
    return UserModel.fromJson(response as Map<String, dynamic>);
  }

  // Çalışan şifresini sıfırla
  Future<void> resetEmployeePassword(String id, String newPassword) async {
    await ApiClient.post(
      '/employees/$id/reset-password',
      {'newPassword': newPassword},
    );
  }

  // Çalışanı sil
  Future<void> deleteEmployee(String id) async {
    await ApiClient.delete('/employees/$id');
  }
}
