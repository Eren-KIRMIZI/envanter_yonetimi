import '../../../core/providers/base_provider.dart';
import '../services/favorites_service.dart';

class FavoritesProvider extends BaseProvider {
  Set<String> _favoriteIds = {};

  Set<String> get favoriteIds => _favoriteIds;

  bool isFavorite(String productId) => _favoriteIds.contains(productId);

  Future<void> loadFavorites() async {
    final result = await guard(
      FavoritesService.fetchAll,
      fallback: 'Favoriler yüklenirken hata oluştu',
    );
    if (result != null) {
      _favoriteIds = result;
      notifyListeners();
    }
  }

  Future<void> toggleFavorite(String productId) async {
    final isFav = _favoriteIds.contains(productId);
    try {
      if (isFav) {
        await FavoritesService.remove(productId);
        _favoriteIds.remove(productId);
      } else {
        await FavoritesService.add(productId);
        _favoriteIds.add(productId);
      }
      notifyListeners();
    } catch (e) {
      setError(e, message: 'Favori güncellenirken hata oluştu');
      rethrow;
    }
  }
}
