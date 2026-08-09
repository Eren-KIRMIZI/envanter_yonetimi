import 'package:flutter/foundation.dart';
import '../../../shared/models/appointment_model.dart';
import '../../../core/services/api_client.dart';

class AppointmentProvider with ChangeNotifier {
  List<AppointmentModel> _appointments = [];
  bool _isLoading = false;
  String? _errorMessage;
  DateTime _selectedDate = DateTime.now();

  List<AppointmentModel> get appointments => _appointments;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DateTime get selectedDate => _selectedDate;

  // Belirli bir günün randevularını getir
  List<AppointmentModel> getAppointmentsForDate(DateTime date) {
    return _appointments.where((appointment) {
      return appointment.appointmentDate.year == date.year &&
             appointment.appointmentDate.month == date.month &&
             appointment.appointmentDate.day == date.day;
    }).toList()
      ..sort((a, b) => a.appointmentDate.compareTo(b.appointmentDate));
  }

  // Tarih seçimi
  void selectDate(DateTime date) {
    _selectedDate = date;
    notifyListeners();
  }

  // Randevuları yükle
  Future<void> listenToAppointments() async {
    try {
      _isLoading = true;
      notifyListeners();

      final data = await ApiClient.get('/appointments');
      _appointments = (data as List)
          .map((e) => AppointmentModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      _errorMessage = 'Randevular yüklenirken hata: $e';
      print('Error loading appointments: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Randevu Ekle
  Future<void> addAppointment({
    required String customerName,
    required String customerPhone,
    required String businessId, // Seçilen işletme ID'si
    required DateTime date,
    required DateTime time,
    String? customerEmail,
    String? notes,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      // Tarih ve zamanı birleştir
      final appointmentDateTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );

      await ApiClient.post('/appointments', {
        'businessId': businessId,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'customerEmail': customerEmail,
        'appointmentDate': appointmentDateTime.toIso8601String(),
        'notes': notes,
      });

      // Listeyi güncelle
      await listenToAppointments();
    } catch (e) {
      _errorMessage = 'Randevu eklenemedi: $e';
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  // Randevu Durumu Güncelle
  Future<void> updateStatus(String id, String newStatus) async {
    try {
      await ApiClient.put('/appointments/$id/status', {'status': newStatus});
      await listenToAppointments();
    } catch (e) {
      print('Status update error: $e');
      rethrow;
    }
  }

  // Randevu Sil
  Future<void> deleteAppointment(String id) async {
    try {
      await ApiClient.delete('/appointments/$id');
      await listenToAppointments();
    } catch (e) {
      print('Delete error: $e');
      rethrow;
    }
  }
}
