import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_marketplace/features/marketplace/domain/product_entities.dart';
import 'package:campus_marketplace/features/shopping_cart/domain/cart_entities.dart';
import 'package:campus_marketplace/core/services/api_service.dart';
import 'package:campus_marketplace/features/authentication/presentation/providers/auth_provider.dart';

final cartProvider = StateNotifierProvider<CartNotifier, List<CartItem>>((ref) {
  return CartNotifier(ref);
});

class CartNotifier extends StateNotifier<List<CartItem>> {
  final Ref _ref;
  CartNotifier(this._ref) : super([]) {
    _loadCart();
  }

  bool get _isLoggedIn => _ref.read(authProvider) != null;

  Future<void> _loadCart() async {
    if (!_isLoggedIn) return;
    try {
      final data = await ApiService.getCart();
      final items = (data['items'] as List).map((i) {
        final product = Product(
          id: i['product_id'],
          name: i['name'],
          description: '',
          price: double.parse(i['price'].toString()),
          imageUrl: (i['image_url'] != null && i['image_url'].toString() != 'null') ? i['image_url'].toString() : '',
          category: Category(id: '1', name: i['category'] ?? '', icon: '📦'),
          merchantId: i['merchant_id'] ?? '',
          merchantName: i['merchant_name'] ?? '',
          status: ProductStatus.approved,
        );
        return CartItem(id: i['id'], product: product, quantity: i['quantity']);
      }).toList();
      state = items;
    } catch (_) {}
  }

  Future<void> addItem(Product product, [int quantity = 1]) async {
    // Optimistic update
    final existingIndex = state.indexWhere((item) => item.product.id == product.id);
    if (existingIndex >= 0) {
      final existing = state[existingIndex];
      state = [
        ...state.sublist(0, existingIndex),
        CartItem(id: existing.id, product: existing.product, quantity: existing.quantity + quantity),
        ...state.sublist(existingIndex + 1),
      ];
    } else {
      state = [...state, CartItem(id: product.id, product: product, quantity: quantity)];
    }

    if (_isLoggedIn) {
      try {
        await ApiService.addToCart(product.id, quantity);
      } catch (_) {}
    }
  }

  Future<void> incrementQuantity(String itemId) async {
    final item = state.firstWhere((i) => i.id == itemId, orElse: () => state.first);
    state = [
      for (final i in state)
        if (i.id == itemId) CartItem(id: i.id, product: i.product, quantity: i.quantity + 1) else i,
    ];
    if (_isLoggedIn) {
      try {
        await ApiService.updateCartItem(item.product.id, item.quantity + 1);
      } catch (_) {}
    }
  }

  Future<void> decrementQuantity(String itemId) async {
    final item = state.firstWhere((i) => i.id == itemId, orElse: () => state.first);
    if (item.quantity <= 1) {
      await removeItem(itemId);
      return;
    }
    state = [
      for (final i in state)
        if (i.id == itemId && i.quantity > 1)
          CartItem(id: i.id, product: i.product, quantity: i.quantity - 1)
        else i,
    ];
    if (_isLoggedIn) {
      try {
        await ApiService.updateCartItem(item.product.id, item.quantity - 1);
      } catch (_) {}
    }
  }

  Future<void> removeItem(String itemId, [String? productId]) async {
    final item = state.firstWhere((i) => i.id == itemId,
        orElse: () => state.isNotEmpty ? state.first : CartItem(id: itemId, product: state.first.product, quantity: 1));
    final pid = productId ?? item.product.id;
    state = state.where((i) => i.id != itemId).toList();
    if (_isLoggedIn) {
      try {
        await ApiService.removeFromCart(pid);
      } catch (_) {}
    }
  }

  Future<void> clearCart() async {
    state = [];
    if (_isLoggedIn) {
      try {
        await ApiService.clearCart();
      } catch (_) {}
    }
  }

  double get totalAmount => state.fold(0, (sum, item) => sum + item.totalPrice);
}
