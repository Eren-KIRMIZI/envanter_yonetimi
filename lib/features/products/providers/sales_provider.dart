import '../../../core/providers/base_provider.dart';
import '../../../shared/models/sales_model.dart';
import '../services/sales_service.dart';

class SalesProvider extends BaseProvider {
  List<SalesModel> _sales = [];

  // Getters
  List<SalesModel> get sales => _sales;

  // Satış ekle
  Future<String> addSale({
    required String productId,
    required String productName,
    required double quantity,
    required double unitPrice,
    required String createdBy,
    String? creditId,
    String saleType = 'cash',
    String? clientOpId,
  }) async {
    final result = await guard(
      () => SalesService.create(
        productId: productId,
        productName: productName,
        quantity: quantity,
        unitPrice: unitPrice,
        creditId: creditId,
        saleType: saleType,
        clientOpId: clientOpId,
      ),
      rethrowError: true,
      fallback: 'Satış eklenirken hata oluştu',
    );
    return result ?? '';
  }

  // Ürüne göre satışları getir
  Future<List<SalesModel>> getSalesByProduct(String productId) async {
    try {
      return await SalesService.byProduct(productId);
    } catch (_) {
      return [];
    }
  }

  // En çok satan ürünler (satış adedine göre)
  Future<List<Map<String, dynamic>>> getTopProducts({
    int days = 30,
    int limit = 10,
  }) async {
    try {
      return await SalesService.top(days: days, limit: limit);
    } catch (_) {
      return [];
    }
  }

  // Tüm satış istatistiklerini getir
  Future<Map<String, Map<String, dynamic>>> getAllSalesStats(
    String productId,
  ) async {
    return SalesService.stats(productId);
  }

  // Tüm satışları yükle
  Future<void> loadAllSales() async {
    final result = await guard(
      SalesService.fetchAll,
      fallback: 'Satışlar yüklenirken hata oluştu',
    );
    if (result != null) {
      _sales = result;
      notifyListeners();
    }
  }

  // Son N satışı getir
  Future<List<SalesModel>> getRecentSales({int limit = 50}) async {
    try {
      return await SalesService.recent(limit: limit);
    } catch (_) {
      return [];
    }
  }

  // Bugünkü satışları getir
  Future<List<SalesModel>> getTodaySales() async {
    try {
      return await SalesService.today();
    } catch (_) {
      return [];
    }
  }

  // Son N günün günlük satış toplamları (dashboard grafiği)
  Future<List<Map<String, dynamic>>> getDailySales({int days = 7}) async {
    try {
      return await SalesService.daily(days: days);
    } catch (_) {
      return [];
    }
  }

  // Toplam satış tutarı
  double get totalSalesAmount {
    return _sales.fold(0, (sum, sale) => sum + sale.totalPrice);
  }

  // Satışı iade et / iptal et (stok atomik geri yüklenir)
  Future<void> refundSale(String saleId, {String reason = 'Satış iptali'}) async {
    await guard(
      () => SalesService.refund(saleId, reason: reason),
      rethrowError: true,
      fallback: 'Satış iade edilirken hata oluştu',
    );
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
  }

  // Toplam satış adedi
  double get totalSalesQuantity {
    return _sales.fold(0, (sum, sale) => sum + sale.quantity);
  }
}
