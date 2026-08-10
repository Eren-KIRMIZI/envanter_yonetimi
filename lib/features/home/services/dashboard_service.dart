import '../../../core/services/api_client.dart';

class DashboardService {
  // Dashboard özet verilerini getir
  static Future<Map<String, dynamic>> fetchSummary() async {
    final data = await ApiClient.get('/dashboard/summary');
    return (data as Map?)?.cast<String, dynamic>() ?? {};
  }
}
