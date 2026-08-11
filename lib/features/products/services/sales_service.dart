import '../../../core/services/api_client.dart';
import '../../../shared/models/sales_model.dart';

/// Satis islemleri (liste, istatistik, ekleme, iade).
/// Provider'lar bu sinif uzerinden API'ye ulasir; gelen JSON'u modellere cevirir.
class SalesService {
  SalesService._();

  static Future<String> create({
    required String productId,
    required String productName,
    required double quantity,
    required double unitPrice,
    String? creditId,
    String saleType = 'cash',
    String? clientOpId,
  }) async {
    final data = await ApiClient.post('/sales', {
      'productId': productId,
      'productName': productName,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'creditId': creditId,
      'saleType': saleType,
      'clientOpId': clientOpId,
    });
    return (data['id'] ?? '').toString();
  }

  static Future<List<SalesModel>> fetchAll() async {
    final data = await ApiClient.get('/sales');
    return _toList(data);
  }

  static Future<List<SalesModel>> recent({int limit = 50}) async {
    final data = await ApiClient.get('/sales/recent?limit=$limit');
    return _toList(data);
  }

  static Future<List<SalesModel>> today() async {
    final data = await ApiClient.get('/sales/today');
    return _toList(data);
  }

  static Future<List<SalesModel>> byProduct(String productId) async {
    final data = await ApiClient.get('/sales/product/$productId');
    return _toList(data);
  }

  static Future<List<Map<String, dynamic>>> daily({int days = 7}) async {
    final data = await ApiClient.get('/sales/daily?days=$days');
    return (data as List).map((e) => e as Map<String, dynamic>).toList();
  }

  static Future<List<Map<String, dynamic>>> top({
    int days = 30,
    int limit = 10,
  }) async {
    final data = await ApiClient.get('/sales/top?days=$days&limit=$limit');
    return (data as List).map((e) => e as Map<String, dynamic>).toList();
  }

  static Future<Map<String, Map<String, dynamic>>> stats(String productId) async {
    final data = await ApiClient.get('/sales/product/$productId/stats');
    Map<String, dynamic> summarize(Map<String, dynamic> m) => {
          'count': m['count'] ?? 0,
          'quantity': (m['quantity'] ?? 0.0).toDouble(),
          'amount': (m['amount'] ?? 0.0).toDouble(),
          'profit': (m['profit'] ?? 0.0).toDouble(),
        };
    return {
      'weekly': summarize(data['weekly']),
      'monthly': summarize(data['monthly']),
      'yearly': summarize(data['yearly']),
    };
  }

  static Future<void> refund(String saleId, {String reason = 'Satış iptali'}) async {
    await ApiClient.post('/sales/$saleId/refund', {'reason': reason});
  }

  static List<SalesModel> _toList(dynamic data) {
    return (data as List)
        .map((e) => SalesModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
