import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_marketplace/features/orders/presentation/providers/order_providers.dart';
import 'package:campus_marketplace/features/orders/domain/order_entities.dart';
import 'package:campus_marketplace/core/providers/notification_provider.dart';

class AdminDeliveryScreen extends ConsumerWidget {
  const AdminDeliveryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(orderProvider)
        .where((o) =>
            o.status == OrderStatus.confirmed ||
            o.status == OrderStatus.outForDelivery)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Delivery Coordination')),
      body: orders.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.local_shipping_outlined, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text('No active deliveries',
                      style: TextStyle(color: Colors.grey, fontSize: 16)),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) =>
                  _DeliveryCard(order: orders[index]),
            ),
    );
  }
}

class _DeliveryCard extends ConsumerWidget {
  final Order order;
  const _DeliveryCard({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Order #${order.id.length > 8 ? order.id.substring(order.id.length - 6) : order.id}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                _StatusBadge(status: order.status),
              ],
            ),
            const Divider(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('From (Merchant)',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                              fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(order.merchantName,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      const Text('To (Student)',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                              fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(order.studentName,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(order.studentPhone,
                          style: const TextStyle(color: Colors.grey, fontSize: 13)),
                      Text(order.deliveryLocation,
                          style: const TextStyle(fontSize: 13)),
                      if (order.deliveryInstructions.isNotEmpty)
                        Text('Note: ${order.deliveryInstructions}',
                            style: const TextStyle(
                                color: Colors.orange, fontSize: 12, fontStyle: FontStyle.italic)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.local_shipping, color: Color(0xFF1A237E), size: 28),
                      const SizedBox(height: 4),
                      Text('ETB ${order.totalAmount}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(order.paymentMethod,
                          style: const TextStyle(color: Colors.grey, fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Calling ${order.merchantName}...')),
                    ),
                    icon: const Icon(Icons.call_outlined, size: 16),
                    label: const Text('Merchant'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Calling ${order.studentName}...')),
                    ),
                    icon: const Icon(Icons.call_outlined, size: 16),
                    label: const Text('Student'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (order.status == OrderStatus.confirmed)
              ElevatedButton.icon(
                onPressed: () {
                  ref
                      .read(orderProvider.notifier)
                      .updateOrderStatus(order.id, OrderStatus.outForDelivery);
                  ref.read(notificationProvider.notifier).addNotification(
                        title: 'Out for Delivery',
                        body: 'Your order is on its way to ${order.deliveryLocation}.',
                        orderId: order.id,
                      );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Marked as out for delivery')),
                  );
                },
                icon: const Icon(Icons.local_shipping_outlined, size: 16),
                label: const Text('Dispatch for Delivery'),
                style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48)),
              ),
            if (order.status == OrderStatus.outForDelivery)
              ElevatedButton.icon(
                onPressed: () {
                  ref
                      .read(orderProvider.notifier)
                      .updateOrderStatus(order.id, OrderStatus.delivered);
                  ref.read(notificationProvider.notifier).addNotification(
                        title: 'Order Delivered!',
                        body: 'Your order has been delivered. Enjoy!',
                        orderId: order.id,
                      );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Order marked as delivered'),
                        backgroundColor: Colors.green),
                  );
                },
                icon: const Icon(Icons.check_circle_outline, size: 16),
                label: const Text('Confirm Delivery'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final OrderStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case OrderStatus.confirmed:
        color = Colors.blue;
        break;
      case OrderStatus.outForDelivery:
        color = Colors.teal;
        break;
      default:
        color = Colors.grey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        status.name.toUpperCase(),
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}
