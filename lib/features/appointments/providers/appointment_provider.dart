import '../../../core/providers/base_provider.dart';
import '../../../shared/models/appointment_model.dart';
import '../services/appointment_service.dart';

class AppointmentProvider extends BaseProvider {
  List<AppointmentModel> _appointments = [];
  DateTime _selectedDate = DateTime.now();

  List<AppointmentModel> get appointments => _appointments;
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
    final result = await guard(
      AppointmentService.fetchAll,
      fallback: 'Randevular yüklenirken hata oluştu',
    );
    if (result != null) {
      _appointments = result;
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
    // Tarih ve zamanı birleştir
    final appointmentDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    await guard(
      () => AppointmentService.create(
        businessId: businessId,
        customerName: customerName,
        customerPhone: customerPhone,
        customerEmail: customerEmail,
        appointmentDate: appointmentDateTime,
        notes: notes,
      ),
      rethrowError: true,
      fallback: 'Randevu eklenemedi',
    );

    // Listeyi güncelle
    await listenToAppointments();
  }

  // Randevu Durumu Güncelle
  Future<void> updateStatus(String id, String newStatus) async {
    await guard(
      () => AppointmentService.updateStatus(id, newStatus),
      rethrowError: true,
      fallback: 'Randevu durumu güncellenirken hata oluştu',
    );
    await listenToAppointments();
  }

  // Randevu Sil
  Future<void> deleteAppointment(String id) async {
    await guard(
      () => AppointmentService.delete(id),
      rethrowError: true,
      fallback: 'Randevu silinirken hata oluştu',
    );
    await listenToAppointments();
  }
}
