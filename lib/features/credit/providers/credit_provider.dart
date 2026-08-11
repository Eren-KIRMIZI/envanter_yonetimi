import '../../../core/providers/base_provider.dart';
import '../../../shared/models/credit_model.dart';
import '../services/credit_service.dart';

class CreditProvider extends BaseProvider {
  List<CreditModel> _credits = [];

  // Getters
  List<CreditModel> get credits => _credits;

  // Aktif veresiyeler (ödenmemiş ve vadesi geçmemiş)
  List<CreditModel> get activeCredits => _credits
      .where((credit) => !credit.isPaid && !credit.isOverdue)
      .toList();

  // Ödenmiş veresiyeler
  List<CreditModel> get paidCredits =>
      _credits.where((credit) => credit.isPaid).toList();

  // Vadesi geçen veresiyeler
  List<CreditModel> get overdueCredits =>
      _credits.where((credit) => credit.isOverdue).toList();

  // Toplam veresiye tutarı
  double get totalCreditAmount =>
      _credits.fold(0.0, (sum, credit) => sum + credit.remainingAmount);

  // Toplam aktif veresiye sayısı
  int get activeCreditCount => activeCredits.length;

  // Veresiye kayıtlarını yükle
  Future<void> loadCredits() async {
    final result = await guard(
      CreditService.fetchAll,
      fallback: 'Veresiye kayıtları yüklenirken hata oluştu',
    );
    if (result != null) {
      _credits = result;
      notifyListeners();
    }
  }

  // Yeni veresiye ekle
  Future<String> addCredit({
    required String customerName,
    required String customerSurname,
    required String customerPhone,
    required List<CreditItem> items,
    required double totalAmount,
    DateTime? dueDate,
    String notes = '',
    required String createdBy,
    String? clientOpId,
  }) async {
    final id = await guard(
      () => CreditService.create(
        customerName: customerName,
        customerSurname: customerSurname,
        customerPhone: customerPhone,
        items: items,
        totalAmount: totalAmount,
        dueDate: dueDate,
        notes: notes,
        clientOpId: clientOpId,
      ),
      rethrowError: true,
      fallback: 'Veresiye eklenirken hata oluştu',
    );
    if (id != null && id.isNotEmpty) {
      await loadCredits();
      return id;
    }
    return '';
  }

  // Veresiye güncelle
  Future<void> updateCredit(String creditId, CreditModel credit) async {
    await guard(
      () => CreditService.update(creditId, credit),
      rethrowError: true,
      fallback: 'Veresiye güncellenirken hata oluştu',
    );
    await loadCredits();
  }

  // Veresiye sil
  Future<void> deleteCredit(String creditId) async {
    await guard(
      () => CreditService.delete(creditId),
      rethrowError: true,
      fallback: 'Veresiye silinirken hata oluştu',
    );
    await loadCredits();
  }

  // Ödeme ekle
  Future<void> addPayment({
    required String creditId,
    required double amount,
    required String method,
    String notes = '',
    required String receivedBy,
    String? clientOpId,
  }) async {
    await guard(
      () => CreditService.addPayment(
        creditId: creditId,
        amount: amount,
        method: method,
        notes: notes,
        clientOpId: clientOpId,
      ),
      rethrowError: true,
      fallback: 'Ödeme eklenirken hata oluştu',
    );
    await loadCredits();
  }

  // Müşteri adına göre veresiye ara
  List<CreditModel> searchCredits(String query) {
    if (query.isEmpty) return _credits;

    query = query.toLowerCase().trim();
    return _credits.where((credit) {
      return credit.customerFullName.toLowerCase().contains(query) ||
          credit.customerPhone.contains(query);
    }).toList();
  }

  // ID ile veresiye bul
  CreditModel? getCreditById(String creditId) {
    try {
      return _credits.firstWhere((credit) => credit.id == creditId);
    } catch (e) {
      return null;
    }
  }
}
