import '../../../core/services/api_client.dart';
import '../../../shared/models/appointment_model.dart';

class AppointmentService {
  // Tüm randevuları getir
  static Future<List<AppointmentModel>> fetchAll() async {
    final data = await ApiClient.get('/appointments');
    return (data as List)
        .map((e) => AppointmentModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // Yeni randevu ekle
  static Future<void> create({
    required String businessId,
    required String customerName,
    required String customerPhone,
    String? customerEmail,
    required DateTime appointmentDate,
    String? notes,
  }) async {
    await ApiClient.post('/appointments', {
      'businessId': businessId,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'customerEmail': customerEmail,
      'appointmentDate': appointmentDate.toIso8601String(),
      'notes': notes,
    });
  }

  // Randevu durumunu güncelle
  static Future<void> updateStatus(String id, String newStatus) async {
    await ApiClient.put('/appointments/$id/status', {'status': newStatus});
  }

  // Randevu sil
  static Future<void> delete(String id) async {
    await ApiClient.delete('/appointments/$id');
  }
}
