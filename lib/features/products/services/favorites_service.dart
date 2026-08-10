import '../../../core/services/api_client.dart';

class FavoritesService {
  // Favori ürün ID'lerini getir
  static Future<Set<String>> fetchAll() async {
    final data = await ApiClient.get('/favorites');
    return (data as List).map((e) => e.toString()).toSet();
  }

  // Favori ekle
  static Future<void> add(String productId) async {
    await ApiClient.post('/favorites/$productId', {});
  }

  // Favori kaldır
  static Future<void> remove(String productId) async {
    await ApiClient.delete('/favorites/$productId');
  }
}
