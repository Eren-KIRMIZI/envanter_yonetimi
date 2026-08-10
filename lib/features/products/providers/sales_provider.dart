import 'package:flutter/foundation.dart';
import '../../../shared/models/sales_model.dart';
import '../../../core/services/api_client.dart';

class SalesProvider with ChangeNotifier {
  List<SalesModel> _sales = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  List<SalesModel> get sales => _sales;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Satış ekle
  Future<String> addSale({
    required String productId,
    required String productName,
    required double quantity,
    required double unitPrice,
    required String createdBy,
    String? creditId,
    String saleType = 'cash',
  }) async {
    try {
      final data = await ApiClient.post('/sales', {
        'productId': productId,
        'productName': productName,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'creditId': creditId,
        'saleType': saleType,
      });
      return (data['id'] ?? '').toString();
    } catch (e) {
      _errorMessage = 'Satış eklenirken hata oluştu: $e';
      print('Error adding sale: $e');
      rethrow;
    }
  }

  // Ürüne göre satışları getir
  Future<List<SalesModel>> getSalesByProduct(String productId) async {
    try {
      final data = await ApiClient.get('/sales/product/$productId');
      return (data as List)
          .map((e) => SalesModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting sales by product: $e');
      return [];
    }
  }

  // En çok satan ürünler (satış adedine göre)
  Future<List<Map<String, dynamic>>> getTopProducts({
    int days = 30,
    int limit = 10,
  }) async {
    try {
      final data = await ApiClient.get('/sales/top?days=$days&limit=$limit');
      return (data as List).map((e) => e as Map<String, dynamic>).toList();
    } catch (e) {
      print('Error getting top products: $e');
      return [];
    }
  }

  // Tüm satış istatistiklerini getir
  Future<Map<String, Map<String, dynamic>>> getAllSalesStats(
    String productId,
  ) async {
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

  // Tüm satışları yükle
  Future<void> loadAllSales() async {
    try {
      _isLoading = true;
      notifyListeners();

      final data = await ApiClient.get('/sales');
      _sales = (data as List)
          .map((e) => SalesModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      _errorMessage = 'Satışlar yüklenirken hata: $e';
      print('Error loading sales: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Son N satışı getir
  Future<List<SalesModel>> getRecentSales({int limit = 50}) async {
    try {
      final data = await ApiClient.get('/sales/recent?limit=$limit');
      return (data as List)
          .map((e) => SalesModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting recent sales: $e');
      return [];
    }
  }

  // Bugünkü satışları getir
  Future<List<SalesModel>> getTodaySales() async {
    try {
      final data = await ApiClient.get('/sales/today');
      return (data as List)
          .map((e) => SalesModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting today sales: $e');
      return [];
    }
  }

  // Son N günün günlük satış toplamları (dashboard grafiği)
  Future<List<Map<String, dynamic>>> getDailySales({int days = 7}) async {
    try {
      final data = await ApiClient.get('/sales/daily?days=$days');
      return (data as List)
          .map((e) => e as Map<String, dynamic>)
          .toList();
    } catch (e) {
      print('Error getting daily sales: $e');
      return [];
    }
  }

  // Toplam satış tutarı
  double get totalSalesAmount {
    return _sales.fold(0, (sum, sale) => sum + sale.totalPrice);
  }

  // Satışı iade et / iptal et (stok atomik geri yüklenir)
  Future<void> refundSale(String saleId, {String reason = 'Satış iptali'}) async {
    try {
      await ApiClient.post('/sales/$saleId/refund', {'reason': reason});
      final index = _sales.indexWhere((s) => s.id == saleId);
      if (index != -1) {
        final updated = SalesModel(
          id: _sales[index].id,
          productId: _sales[index].productId,
          productName: _sales[index].productName,
          quantity: _sales[index].quantity,
          unitPrice: _sales[index].unitPrice,
          totalPrice: _sales[index].totalPrice,
          saleDate: _sales[index].saleDate,
          createdBy: _sales[index].createdBy,
          creditId: _sales[index].creditId,
          saleType: _sales[index].saleType,
          purchasePrice: _sales[index].purchasePrice,
          status: 'refunded',
          refundedAt: DateTime.now(),
          refundReason: reason,
        );
        _sales[index] = updated;
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = 'Satış iade edilirken hata oluştu: $e';
      print('Error refunding sale: $e');
      rethrow;
    }
  }

  // Toplam satış adedi
  double get totalSalesQuantity {
    return _sales.fold(0, (sum, sale) => sum + sale.quantity);
  }

  // Hata mesajını temizle
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
