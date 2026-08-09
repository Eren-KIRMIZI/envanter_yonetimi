import 'package:flutter/foundation.dart';
import '../../../core/services/api_client.dart';

class FavoritesProvider extends ChangeNotifier {
  Set<String> _favoriteIds = {};
  bool _isLoading = false;

  Set<String> get favoriteIds => _favoriteIds;
  bool get isLoading => _isLoading;

  bool isFavorite(String productId) => _favoriteIds.contains(productId);

  Future<void> loadFavorites() async {
    try {
      _isLoading = true;
      notifyListeners();
      final data = await ApiClient.get('/favorites');
      _favoriteIds = (data as List).map((e) => e.toString()).toSet();
    } catch (e) {
      print('Error loading favorites: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleFavorite(String productId) async {
    final isFav = _favoriteIds.contains(productId);
    try {
      if (isFav) {
        await ApiClient.delete('/favorites/$productId');
        _favoriteIds.remove(productId);
      } else {
        await ApiClient.post('/favorites/$productId', {});
        _favoriteIds.add(productId);
      }
      notifyListeners();
    } catch (e) {
      print('Error toggling favorite: $e');
      rethrow;
    }
  }
}
