import '../../../core/services/api_client.dart';
import '../../../shared/models/product_model.dart';
import '../../../shared/models/user_model.dart';

class PublicService {
  // Vitrin kataloğundaki tüm ürünleri getir (public; tüm işletmeler)
  static Future<List<ProductModel>> fetchAllProducts() async {
    final data = await ApiClient.get('/public/products');
    return (data as List)
        .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // Vitrindeki tüm işletmeleri getir
  static Future<List<UserModel>> fetchBusinesses() async {
    final data = await ApiClient.get('/public/businesses');
    return (data as List)
        .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // Tek bir işletmeyi getir
  static Future<UserModel> fetchBusiness(String businessId) async {
    final data = await ApiClient.get('/public/businesses/$businessId');
    return UserModel.fromJson(data as Map<String, dynamic>);
  }

  // Bir işletmenin vitrin ürünlerini getir
  static Future<List<ProductModel>> fetchBusinessProducts(
    String businessId,
  ) async {
    final data = await ApiClient.get('/public/businesses/$businessId/products');
    return (data as List)
        .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
