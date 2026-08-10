import '../../../core/providers/base_provider.dart';
import '../../../shared/models/product_model.dart';
import '../services/product_service.dart';

class ProductProvider extends BaseProvider {
  List<ProductModel> _products = [];

  // Getters
  List<ProductModel> get products => _products;

  // Kategoriye göre filtrelenmiş ürünler
  List<ProductModel> getProductsByCategory(String category) {
    if (category.isEmpty || category == 'Tümü') {
      return _products;
    }
    return _products.where((product) => product.category == category).toList();
  }

  // Arama - Gelişmiş arama algoritması
  List<ProductModel> searchProducts(String query) {
    if (query.isEmpty) return _products;

    query = query.toLowerCase().trim();

    // Tam eşleşme öncelikli sonuçlar
    final exactMatches = <ProductModel>[];
    final partialMatches = <ProductModel>[];

    for (final product in _products) {
      final name = product.name.toLowerCase();
      final brand = product.brand.toLowerCase();
      final category = product.category.toLowerCase();
      final barcode = product.barcode.toLowerCase();
      final description = product.description.toLowerCase();

      // Tam eşleşme kontrolü (yüksek öncelik)
      if (name == query ||
          brand == query ||
          category == query ||
          barcode == query) {
        exactMatches.add(product);
        continue;
      }

      // Kısmi eşleşme kontrolü
      if (name.contains(query) ||
          brand.contains(query) ||
          category.contains(query) ||
          barcode.contains(query) ||
          description.contains(query)) {
        partialMatches.add(product);
      }
    }

    // Tam eşleşmeleri önce, sonra kısmi eşleşmeleri döndür
    return [...exactMatches, ...partialMatches];
  }

  // Düşük stok ürünleri
  List<ProductModel> getLowStockProducts() {
    return _products
        .where((product) => product.stock <= product.minStock)
        .toList();
  }

  // Ürünleri yükle
  Future<void> loadProducts() async {
    final result = await guard(
      ProductService.fetchAll,
      fallback: 'Ürünler yüklenirken hata oluştu',
    );
    if (result != null) {
      _products = result;
      notifyListeners();
    }
  }

  // Yeni ürün ekle
  Future<String> addProduct(Map<String, dynamic> productData) async {
    final result = await guard(() async {
      final created = await ProductService.create(productData);
      // Yerel listeyi güncelle
      await loadProducts();
      return created.id;
    }, rethrowError: true, fallback: 'Ürün eklenirken hata oluştu');
    return result ?? '';
  }

  // Ürün güncelle
  Future<void> updateProduct(
    String productId,
    Map<String, dynamic> productData,
  ) async {
    await guard(() async {
      await ProductService.update(productId, productData);
      // Yerel listeyi güncelle
      await loadProducts();
    }, rethrowError: true, fallback: 'Ürün güncellenirken hata oluştu');
  }

  // Ürün sil (soft delete)
  Future<void> deleteProduct(String productId) async {
    await guard(() async {
      await ProductService.delete(productId);
      // Yerel listeyi güncelle
      await loadProducts();
    }, rethrowError: true, fallback: 'Ürün silinirken hata oluştu');
  }

  // Stok güncelle
  Future<void> updateStock(
    String productId,
    double newStock,
    String reason,
  ) async {
    await guard(() async {
      await ProductService.updateStock(productId, newStock, reason);
      // Yerel listeyi güncelle
      await loadProducts();
    }, rethrowError: true, fallback: 'Stok güncellenirken hata oluştu');
  }

  // Ürün stok hareketlerini getir
  Future<List<dynamic>> getMovements(String productId) async {
    try {
      return await ProductService.movements(productId);
    } catch (_) {
      return [];
    }
  }

  // ID ile ürün bul
  ProductModel? getProductById(String productId) {
    try {
      return _products.firstWhere((product) => product.id == productId);
    } catch (e) {
      return null;
    }
  }

  // Barkod ile ürün bul
  ProductModel? getProductByBarcode(String barcode) {
    try {
      return _products.firstWhere((product) => product.barcode == barcode);
    } catch (e) {
      return null;
    }
  }
}
