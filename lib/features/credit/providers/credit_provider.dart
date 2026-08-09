import 'package:flutter/foundation.dart';
import '../../../shared/models/credit_model.dart';
import '../../../core/services/api_client.dart';

class CreditProvider with ChangeNotifier {
  List<CreditModel> _credits = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  List<CreditModel> get credits => _credits;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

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
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      // Sunucu, vadesi geçen kayıtları otomatik işaretler
      final data = await ApiClient.get('/credits');
      _credits = (data as List)
          .map((e) => CreditModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      _errorMessage = 'Veresiye kayıtları yüklenirken hata oluştu: $e';
      print('Error loading credits: $e');
    } finally {
      _isLoading = false;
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
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final data = await ApiClient.post('/credits', {
        'customerName': customerName,
        'customerSurname': customerSurname,
        'customerPhone': customerPhone,
        'items': items.map((e) => e.toMap()).toList(),
        'totalAmount': totalAmount,
        'dueDate': dueDate?.toIso8601String(),
        'notes': notes,
      });

      // Listeyi yeniden yükle
      await loadCredits();

      return (data['id'] ?? '').toString();
    } catch (e) {
      _errorMessage = 'Veresiye eklenirken hata oluştu: $e';
      print('Error adding credit: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Veresiye güncelle
  Future<void> updateCredit(String creditId, CreditModel credit) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final body = credit.toJson();
      body['dueDate'] = credit.dueDate?.toIso8601String();

      await ApiClient.put('/credits/$creditId', body);

      // Listeyi yeniden yükle
      await loadCredits();
    } catch (e) {
      _errorMessage = 'Veresiye güncellenirken hata oluştu: $e';
      print('Error updating credit: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Veresiye sil
  Future<void> deleteCredit(String creditId) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await ApiClient.delete('/credits/$creditId');

      // Listeyi yeniden yükle
      await loadCredits();
    } catch (e) {
      _errorMessage = 'Veresiye silinirken hata oluştu: $e';
      print('Error deleting credit: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Ödeme ekle
  Future<void> addPayment({
    required String creditId,
    required double amount,
    required String method,
    String notes = '',
    required String receivedBy,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await ApiClient.post('/credits/$creditId/payments', {
        'amount': amount,
        'method': method,
        'notes': notes,
      });

      // Listeyi yeniden yükle
      await loadCredits();
    } catch (e) {
      _errorMessage = 'Ödeme eklenirken hata oluştu: $e';
      print('Error adding payment: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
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

  // Hata mesajını temizle
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
