import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_marketplace/features/marketplace/domain/product_entities.dart';
import 'package:campus_marketplace/core/services/api_service.dart';

final favoritesProvider =
    StateNotifierProvider<FavoritesNotifier, List<Product>>((ref) {
  return FavoritesNotifier();
});

class FavoritesNotifier extends StateNotifier<List<Product>> {
  FavoritesNotifier() : super([]);

  Future<void> load() async {
    try {
      final token = await ApiService.getToken();
      if (token == null) return;
      final data = await ApiService.getFavorites();
      state = (data['favorites'] as List).map((p) => _fromJson(p)).toList();
    } catch (_) {}
  }

  Future<void> toggleFavorite(Product product) async {
    final isFav = state.any((p) => p.id == product.id);
    // Optimistic
    state = isFav
        ? state.where((p) => p.id != product.id).toList()
        : [...state, product];
    try {
      if (isFav) {
        await ApiService.removeFavorite(product.id);
      } else {
        await ApiService.addFavorite(product.id);
      }
    } catch (_) {
      // Revert
      state = isFav
          ? [...state, product]
          : state.where((p) => p.id != product.id).toList();
    }
  }

  bool isFavorite(String id) => state.any((p) => p.id == id);

  static Product _fromJson(Map<String, dynamic> p) => Product(
        id: p['id'] as String,
        name: p['name'] as String,
        description: p['description'] ?? '',
        price: double.parse(p['price'].toString()),
        imageUrl: (p['image_url'] != null && p['image_url'].toString() != 'null') ? p['image_url'].toString() : '',
        category: Category(id: '1', name: p['category'] ?? '', icon: '📦'),
        merchantId: p['merchant_id'] ?? '',
        merchantName: p['merchant_name'] ?? '',
        status: ProductStatus.approved,
        rating: double.parse((p['rating'] ?? 0).toString()),
        reviewsCount: int.parse((p['reviews_count'] ?? 0).toString()),
      );
}
