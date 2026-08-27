import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_marketplace/features/orders/domain/order_entities.dart';
import 'package:campus_marketplace/features/marketplace/domain/product_entities.dart';
import 'package:campus_marketplace/core/services/api_service.dart';
import 'package:campus_marketplace/features/authentication/presentation/providers/auth_provider.dart';

final orderProvider = StateNotifierProvider<OrderNotifier, List<Order>>((ref) {
  return OrderNotifier(ref);
});

class OrderNotifier extends StateNotifier<List<Order>> {
  final Ref _ref;
  OrderNotifier(this._ref) : super([]);

  Future<void> refresh() async {
    final token = await ApiService.getToken();
    if (token == null) return;
    final role = _ref.read(authProvider)?.role.name ?? 'student';
    try {
      Map<String, dynamic> data;
      if (role == 'admin') {
        data = await ApiService.getAllOrders();
      } else if (role == 'merchant') {
        data = await ApiService.getMerchantOrders();
      } else {
        data = await ApiService.getStudentOrders();
      }
      state = (data['orders'] as List).map(_fromJson).toList();
    } catch (_) {}
  }

  Future<void> updateOrderStatus(String orderId, OrderStatus status) async {
    state = [
      for (final o in state)
        if (o.id == orderId) o.copyWith(status: status) else o,
    ];
    try {
      await ApiService.updateOrderStatus(orderId, _toApi(status));
    } catch (_) {}
  }

  Future<void> uploadOrderScreenshot(String orderId, String screenshotUrl) async {
    state = [
      for (final o in state)
        if (o.id == orderId) o.copyWith(paymentScreenshot: screenshotUrl) else o,
    ];
    try {
      await ApiService.uploadOrderScreenshot(orderId, screenshotUrl);
    } catch (_) {}
  }

  static String _toApi(OrderStatus s) {
    switch (s) {
      case OrderStatus.confirmed: return 'confirmed';
      case OrderStatus.outForDelivery: return 'out_for_delivery';
      case OrderStatus.delivered: return 'delivered';
      case OrderStatus.cancelled: return 'cancelled';
      default: return 'pending';
    }
  }

  static Order _fromJson(dynamic o) {
    final items = (o['items'] as List? ?? []).map((i) {
      final p = Product(
        id: i['product_id'] ?? '',
        name: i['product_name'] ?? '',
        description: '',
        price: double.parse((i['price_snapshot'] ?? 0).toString()),
        imageUrl: (i['image_url'] != null && i['image_url'].toString() != 'null') ? i['image_url'].toString() : '',
        category: Category(id: '1', name: '', icon: '📦'),
        merchantId: '',
        merchantName: '',
        status: ProductStatus.approved,
      );
      return OrderItem(product: p, quantity: i['quantity'] ?? 1);
    }).toList();

    return Order(
      id: o['id'],
      items: items,
      totalAmount: double.parse((o['total_price'] ?? 0).toString()),
      studentId: o['student_id'] ?? '',
      studentName: o['student_name'] ?? '',
      studentPhone: o['phone_number'] ?? '',
      studentEmail: o['student_email'] ?? '',
      universityName: o['university_name'] ?? '',
      campusName: o['campus_name'] ?? '',
      merchantId: o['merchant_id'] ?? '',
      merchantName: o['merchant_name'] ?? '',
      orderDate: DateTime.tryParse(o['created_at'] ?? '') ?? DateTime.now(),
      status: _parseStatus(o['status']),
      deliveryLocation: o['delivery_location'] ?? '',
      deliveryInstructions: o['delivery_instructions'] ?? '',
      paymentMethod: o['payment_method'] ?? 'cash',
      paymentScreenshot: o['payment_screenshot'],
    );
  }

  static OrderStatus _parseStatus(String? s) {
    switch (s) {
      case 'confirmed': return OrderStatus.confirmed;
      case 'out_for_delivery': return OrderStatus.outForDelivery;
      case 'delivered': return OrderStatus.delivered;
      case 'cancelled': return OrderStatus.cancelled;
      default: return OrderStatus.pending;
    }
  }
}
