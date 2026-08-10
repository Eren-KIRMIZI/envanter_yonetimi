import '../../../core/services/api_client.dart';
import '../../../shared/models/product_model.dart';

/// Urun CRUD, stok ve hareket islemleri.
/// Provider'lar bu sinif uzerinden API'ye ulasir; gelen JSON'u modellere cevirir.
class ProductService {
  ProductService._();

  /// Ekranlardan gelen map'i temiz JSON'a cevirir.
  static Map<String, dynamic> sanitizeBody(Map<String, dynamic> data) {
    return {
      'name': data['name'] ?? '',
      'brand': data['brand'] ?? '',
      'barcode': data['barcode'] ?? '',
      'sku': data['sku'] ?? '',
      'description': data['description'] ?? '',
      'price': (data['price'] ?? 0).toDouble(),
      'purchasePrice': (data['purchasePrice'] ?? 0).toDouble(),
      'unit': data['unit'] ?? 'adet',
      'stock': (data['stock'] ?? 0).toDouble(),
      'minStock': (data['minStock'] ?? 5).toDouble(),
      'imageUrls': (data['imageUrls'] ?? [])
          .map((u) => ApiClient.stripBaseUrl(u.toString()))
          .toList(),
      'category': data['category'] ?? 'Nalburiye',
      'metadata': data['metadata'],
    };
  }

  static Future<List<ProductModel>> fetchAll() async {
    final data = await ApiClient.get('/products');
    return (data as List)
        .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<ProductModel> create(Map<String, dynamic> body) async {
    final data = await ApiClient.post('/products', sanitizeBody(body));
    return ProductModel.fromJson(data as Map<String, dynamic>);
  }

  static Future<void> update(String productId, Map<String, dynamic> body) async {
    await ApiClient.put('/products/$productId', sanitizeBody(body));
  }

  static Future<void> delete(String productId) async {
    await ApiClient.delete('/products/$productId');
  }

  static Future<ProductModel> updateStock(
    String productId,
    double newStock,
    String reason,
  ) async {
    final data = await ApiClient.post('/products/$productId/stock', {
      'stock': newStock,
      'reason': reason,
    });
    return ProductModel.fromJson(data as Map<String, dynamic>);
  }

  static Future<List<dynamic>> movements(String productId) async {
    final res = await ApiClient.get('/products/$productId/movements');
    if (res is List) return res;
    return (res['movements'] as List?) ?? [];
  }
}
