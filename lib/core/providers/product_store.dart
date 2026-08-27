import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_marketplace/features/marketplace/domain/product_entities.dart';

// Single source of truth for ALL products — loaded from API, no mock data
final globalProductsProvider =
    StateNotifierProvider<GlobalProductsNotifier, List<Product>>((ref) {
  return GlobalProductsNotifier();
});

final allCategories = [
  Category(id: '1', name: 'Electronics', icon: '💻'),
  Category(id: '2', name: 'Dorm Essentials', icon: '🛏️'),
  Category(id: '3', name: 'Books', icon: '📚'),
  Category(id: '4', name: 'Services', icon: '🛠️'),
  Category(id: '5', name: 'Food & Drinks', icon: '🍔'),
  Category(id: '6', name: 'Clothing', icon: '👕'),
];

class GlobalProductsNotifier extends StateNotifier<List<Product>> {
  GlobalProductsNotifier() : super([]);

  List<Product> get approvedProducts =>
      state.where((p) => p.status == ProductStatus.approved).toList();

  void setFromApi(List<Product> products) {
    state = products;
  }

  void addProduct(Product product) {
    state = [product, ...state];
  }

  void updateProduct(Product updated) {
    state = [
      for (final p in state)
        if (p.id == updated.id) updated else p,
    ];
  }

  void deleteProduct(String id) {
    state = state.where((p) => p.id != id).toList();
  }

  void updateStatus(String id, ProductStatus status) {
    state = [
      for (final p in state)
        if (p.id == id) p.copyWith(status: status) else p,
    ];
  }
}
