import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_marketplace/features/marketplace/domain/product_entities.dart';
import 'package:campus_marketplace/core/providers/product_store.dart';
import 'package:campus_marketplace/core/services/api_service.dart';

export 'package:campus_marketplace/core/providers/product_store.dart'
    show globalProductsProvider, allCategories;

final productRepositoryProvider = Provider((_) => _NoOpRater());
class _NoOpRater {
  Future<void> rateProduct(String id, double rating) async {}
}

final categoriesProvider = Provider<List<Category>>((ref) => allCategories);
final selectedCategoryProvider = StateProvider<Category?>((ref) => null);

// Loads from API and syncs into globalProductsProvider
final productsProvider = FutureProvider<List<Product>>((ref) async {
  try {
    final data = await ApiService.getProducts();
    final products = (data['products'] as List)
        .map((p) => _fromJson(p as Map<String, dynamic>))
        .toList();
    ref.read(globalProductsProvider.notifier).setFromApi(products);
    return products;
  } catch (_) {
    return ref.read(globalProductsProvider)
        .where((p) => p.status == ProductStatus.approved)
        .toList();
  }
});

// Sync filtered view from global store (always up to date)
final filteredProductsProvider = Provider<List<Product>>((ref) {
  // Watch productsProvider to trigger reload
  ref.watch(productsProvider);
  final all = ref.watch(globalProductsProvider);
  final category = ref.watch(selectedCategoryProvider);
  final approved = all.where((p) => p.status == ProductStatus.approved);
  if (category == null) return approved.toList();
  return approved.where((p) => p.category.name == category.name).toList();
});

Product _fromJson(Map<String, dynamic> p) => Product(
      id: p['id'],
      name: p['name'],
      description: p['description'] ?? '',
      price: double.parse(p['price'].toString()),
      imageUrl: (p['image_url'] != null && p['image_url'].toString() != 'null')
          ? p['image_url'].toString()
          : '',
      category: Category(
        id: p['category'] ?? '1',
        name: p['category'] ?? 'General',
        icon: _icon(p['category']),
      ),
      merchantId: p['merchant_id'],
      merchantName: p['merchant_name'] ?? '',
      status: p['status'] == 'active' ? ProductStatus.approved : ProductStatus.rejected,
      rating: double.parse((p['rating'] ?? 0).toString()),
      reviewsCount: int.parse((p['reviews_count'] ?? 0).toString()),
    );

String _icon(String? c) {
  switch (c?.toLowerCase()) {
    case 'electronics': return '💻';
    case 'dorm essentials': return '🛏️';
    case 'books': return '📚';
    case 'services': return '🛠️';
    case 'food & drinks': return '🍔';
    case 'clothing': return '👕';
    default: return '📦';
  }
}
