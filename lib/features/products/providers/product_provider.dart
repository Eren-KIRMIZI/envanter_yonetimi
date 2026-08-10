import 'package:flutter/foundation.dart';
import '../../../shared/models/product_model.dart';
import '../../../core/services/api_client.dart';

class ProductProvider with ChangeNotifier {
  List<ProductModel> _products = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  List<ProductModel> get products => _products;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Ekranlardan gelen map'i temiz JSON'a cevirir
  Map<String, dynamic> _cleanBody(Map<String, dynamic> data) {
    return {
      'name': data['name'] ?? '',
      'brand': data['brand'] ?? '',
      'barcode': data['barcode'] ?? '',
      'sku': data['sku'] ?? '',
      'description': data['description'] ?? '',
      'price': (data['price'] ?? 0).toDouble(),
      'purchasePrice': (data['purchasePrice'] ?? 0).toDouble(),
      'unit': data['unit'] ?? 'adet',
      'stock': (data['stock'] ?? 0).toDouble(),
      'minStock': (data['minStock'] ?? 5).toDouble(),
      'imageUrls': (data['imageUrls'] ?? [])
          .map((u) => ApiClient.stripBaseUrl(u.toString()))
          .toList(),
      'category': data['category'] ?? 'Nalburiye',
      'metadata': data['metadata'],
    };
  }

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
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final data = await ApiClient.get('/products');
      _products = (data as List)
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      _errorMessage = 'Ürünler yüklenirken hata oluştu: $e';
      print('Error loading products: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Yeni ürün ekle
  Future<String> addProduct(Map<String, dynamic> productData) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final data = await ApiClient.post('/products', _cleanBody(productData));
      final created = ProductModel.fromJson(data as Map<String, dynamic>);

      // Yerel listeyi güncelle
      await loadProducts();

      return created.id;
    } catch (e) {
      _errorMessage = 'Ürün eklenirken hata oluştu: $e';
      print('Error adding product: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Ürün güncelle
  Future<void> updateProduct(
    String productId,
    Map<String, dynamic> productData,
  ) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await ApiClient.put('/products/$productId', _cleanBody(productData));

      // Yerel listeyi güncelle
      await loadProducts();
    } catch (e) {
      _errorMessage = 'Ürün güncellenirken hata oluştu: $e';
      print('Error updating product: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Ürün sil (soft delete)
  Future<void> deleteProduct(String productId) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await ApiClient.delete('/products/$productId');

      // Yerel listeyi güncelle
      await loadProducts();
    } catch (e) {
      _errorMessage = 'Ürün silinirken hata oluştu: $e';
      print('Error deleting product: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Stok güncelle
  Future<void> updateStock(
    String productId,
    double newStock,
    String reason,
  ) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await ApiClient.post('/products/$productId/stock', {
        'stock': newStock,
        'reason': reason,
      });

      // Yerel listeyi güncelle
      await loadProducts();
    } catch (e) {
      _errorMessage = 'Stok güncellenirken hata oluştu: $e';
      print('Error updating stock: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Ürün stok hareketlerini getir
  Future<List<dynamic>> getMovements(String productId) async {
    try {
      final res = await ApiClient.get('/products/$productId/movements');
      if (res is List) return res;
      return (res['movements'] as List?) ?? [];
    } catch (e) {
      print('Error fetching movements: $e');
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

  // Hata mesajını temizle
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
