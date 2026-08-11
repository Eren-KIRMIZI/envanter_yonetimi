import '../../../core/services/api_client.dart';
import '../../../shared/models/credit_model.dart';

class CreditService {
  // Tüm veresiyeleri getir (sunucu vadesi geçenleri otomatik işaretler)
  static Future<List<CreditModel>> fetchAll() async {
    final data = await ApiClient.get('/credits');
    return (data as List)
        .map((e) => CreditModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // Yeni veresiye ekle
  static Future<String> create({
    required String customerName,
    required String customerSurname,
    required String customerPhone,
    required List<CreditItem> items,
    required double totalAmount,
    DateTime? dueDate,
    String notes = '',
    String? clientOpId,
  }) async {
    final data = await ApiClient.post('/credits', {
      'customerName': customerName,
      'customerSurname': customerSurname,
      'customerPhone': customerPhone,
      'items': items.map((e) => e.toMap()).toList(),
      'totalAmount': totalAmount,
      'dueDate': dueDate?.toIso8601String(),
      'notes': notes,
      'clientOpId': clientOpId,
    });
    return (data['id'] ?? '').toString();
  }

  // Veresiye güncelle
  static Future<void> update(String creditId, CreditModel credit) async {
    await ApiClient.put('/credits/$creditId', credit.toJson());
  }

  // Veresiye sil
  static Future<void> delete(String creditId) async {
    await ApiClient.delete('/credits/$creditId');
  }

  // Ödeme ekle
  static Future<void> addPayment({
    required String creditId,
    required double amount,
    required String method,
    String notes = '',
    String? clientOpId,
  }) async {
    await ApiClient.post('/credits/$creditId/payments', {
      'amount': amount,
      'method': method,
      'notes': notes,
      'clientOpId': clientOpId,
    });
  }
}
