import 'package:campus_marketplace/features/marketplace/domain/product_entities.dart';

enum OrderStatus {
  pending,
  confirmed,
  processing,
  outForDelivery,
  delivered,
  cancelled
}

class OrderItem {
  final Product product;
  final int quantity;

  OrderItem({required this.product, required this.quantity});

  double get totalPrice => product.price * quantity;
}

class Order {
  final String id;
  final List<OrderItem> items;
  final double totalAmount;
  final String studentId;
  final String studentName;
  final String studentPhone;
  final String studentEmail;
  final String universityName;
  final String campusName;
  final String merchantId;
  final String merchantName;
  final DateTime orderDate;
  final OrderStatus status;
  final String deliveryLocation;
  final String deliveryInstructions;
  final String paymentMethod;
  final String? paymentScreenshot;

  Order({
    required this.id,
    required this.items,
    required this.totalAmount,
    required this.studentId,
    required this.studentName,
    required this.studentPhone,
    required this.studentEmail,
    this.universityName = '',
    this.campusName = '',
    required this.merchantId,
    required this.merchantName,
    required this.orderDate,
    required this.status,
    required this.deliveryLocation,
    this.deliveryInstructions = '',
    this.paymentMethod = 'Cash',
    this.paymentScreenshot,
  });

  Order copyWith({OrderStatus? status, String? paymentScreenshot}) {
    return Order(
      id: id,
      items: items,
      totalAmount: totalAmount,
      studentId: studentId,
      studentName: studentName,
      studentPhone: studentPhone,
      studentEmail: studentEmail,
      universityName: universityName,
      campusName: campusName,
      merchantId: merchantId,
      merchantName: merchantName,
      orderDate: orderDate,
      status: status ?? this.status,
      deliveryLocation: deliveryLocation,
      deliveryInstructions: deliveryInstructions,
      paymentMethod: paymentMethod,
      paymentScreenshot: paymentScreenshot ?? this.paymentScreenshot,
    );
  }
}
