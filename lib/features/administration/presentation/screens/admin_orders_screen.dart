import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:campus_marketplace/features/orders/presentation/providers/order_providers.dart';
import 'package:campus_marketplace/features/orders/domain/order_entities.dart';
import 'package:campus_marketplace/core/providers/notification_provider.dart';

class AdminOrdersScreen extends ConsumerStatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  ConsumerState<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends ConsumerState<AdminOrdersScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(orderProvider.notifier).refresh());
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(orderProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Orders'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${orders.length} total',
                style: const TextStyle(color: Color(0xFF1A237E), fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Status filter chips
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: OrderStatus.values.map((s) {
                final count = orders.where((o) => o.status == s).length;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Chip(
                    label: Text('${s.name} ($count)'),
                    backgroundColor: _statusColor(s).withOpacity(0.1),
                    labelStyle: TextStyle(
                        color: _statusColor(s),
                        fontWeight: FontWeight.bold,
                        fontSize: 11),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: orders.isEmpty
                ? const Center(
                    child: Text('No orders yet', style: TextStyle(color: Colors.grey)))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: orders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) =>
                        _AdminOrderCard(order: orders[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return Colors.orange;
      case OrderStatus.confirmed:
        return Colors.blue;
      case OrderStatus.processing:
        return Colors.purple;
      case OrderStatus.outForDelivery:
        return Colors.teal;
      case OrderStatus.delivered:
        return Colors.green;
      case OrderStatus.cancelled:
        return Colors.red;
    }
  }
}

class _AdminOrderCard extends ConsumerWidget {
  final Order order;
  const _AdminOrderCard({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Row(
          children: [
            Expanded(
              child: Text(
                'Order #${order.id.length > 8 ? order.id.substring(order.id.length - 6) : order.id}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
            _StatusChip(status: order.status),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${order.studentName} → ${order.merchantName}',
            style: const TextStyle(fontSize: 12),
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _InfoBlock('Student', [
                        order.studentName,
                        order.studentPhone,
                        order.studentEmail,
                        order.universityName,
                        order.campusName,
                      ]),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _InfoBlock('Merchant', [
                        order.merchantName,
                        'ID: ${order.merchantId}',
                      ]),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _InfoBlock('Delivery', [
                  order.deliveryLocation,
                  if (order.deliveryInstructions.isNotEmpty) order.deliveryInstructions,
                  'Payment: ${order.paymentMethod}',
                  DateFormat('MMM d, y · h:mm a').format(order.orderDate),
                ]),
                const SizedBox(height: 12),
                const Text('Products',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 6),
                ...order.items.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text('${item.product.name} x${item.quantity}',
                                style: const TextStyle(fontSize: 12)),
                          ),
                          Text('ETB ${item.totalPrice}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 12)),
                        ],
                      ),
                    )),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('ETB ${order.totalAmount}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1A237E),
                            fontSize: 16)),
                  ],
                ),
                const SizedBox(height: 12),
                // Payment screenshot
                if (order.paymentScreenshot != null && order.paymentScreenshot!.isNotEmpty) ...[
                  _PaymentScreenshotCard(url: order.paymentScreenshot!),
                  if (order.status == OrderStatus.pending) ...[
                    const SizedBox(height: 12),
                    Card(
                      color: Colors.green.withOpacity(0.05),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: Colors.green, width: 1),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.verified_user_outlined, color: Colors.green),
                                SizedBox(width: 8),
                                Text(
                                  'Payment Verification Required',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'The student has uploaded a payment screenshot. Please verify the transfer and approve or reject the order.',
                              style: TextStyle(fontSize: 12),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      ref.read(orderProvider.notifier).updateOrderStatus(order.id, OrderStatus.confirmed);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Order Approved & Confirmed!'), backgroundColor: Colors.green),
                                      );
                                    },
                                    icon: const Icon(Icons.check, size: 16),
                                    label: const Text('Approve & Confirm', style: TextStyle(fontSize: 12)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      ref.read(orderProvider.notifier).updateOrderStatus(order.id, OrderStatus.cancelled);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Order Rejected & Cancelled!'), backgroundColor: Colors.red),
                                      );
                                    },
                                    icon: const Icon(Icons.close, size: 16),
                                    label: const Text('Reject & Cancel', style: TextStyle(fontSize: 12)),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.red,
                                      side: const BorderSide(color: Colors.red),
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 12),
                // Admin can force-update status
                _StatusDropdown(order: order),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusDropdown extends ConsumerWidget {
  final Order order;
  const _StatusDropdown({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Update Status',
            style: TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: OrderStatus.values.map((s) {
            final isSelected = order.status == s;
            final color = _statusColor(s);
            return GestureDetector(
              onTap: () {
                ref.read(orderProvider.notifier).updateOrderStatus(order.id, s);
                
                // Send notification to student
                _sendNotification(ref, s);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Status updated to ${s.name}'), backgroundColor: Colors.green),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected ? color : color.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: color.withOpacity(0.4)),
                ),
                child: Text(
                  s.name.toUpperCase(),
                  style: TextStyle(
                    color: isSelected ? Colors.white : color,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  void _sendNotification(WidgetRef ref, OrderStatus newStatus) {
    String title = '';
    String body = '';

    switch (newStatus) {
      case OrderStatus.confirmed:
        title = 'Order Confirmed!';
        body = 'Your order #${order.id.substring(order.id.length - 6)} has been confirmed.';
        break;
      case OrderStatus.processing:
        title = 'Preparing Order';
        body = 'The merchant is now preparing your items.';
        break;
      case OrderStatus.outForDelivery:
        title = 'Out for Delivery';
        body = 'Your order is on its way to ${order.deliveryLocation}.';
        break;
      case OrderStatus.delivered:
        title = 'Order Delivered!';
        body = 'Your order has been delivered. Enjoy your purchase!';
        break;
      case OrderStatus.cancelled:
        title = 'Order Cancelled';
        body = 'Your order was cancelled by Administration.';
        break;
      default:
        break;
    }

    if (title.isNotEmpty) {
      ref.read(notificationProvider.notifier).addNotification(
            title: title,
            body: body,
            orderId: order.id,
          );
    }
  }

  Color _statusColor(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending: return Colors.orange;
      case OrderStatus.confirmed: return Colors.blue;
      case OrderStatus.processing: return Colors.purple;
      case OrderStatus.outForDelivery: return Colors.teal;
      case OrderStatus.delivered: return Colors.green;
      case OrderStatus.cancelled: return Colors.red;
    }
  }
}

class _InfoBlock extends StatelessWidget {
  final String title;
  final List<String> lines;
  const _InfoBlock(this.title, this.lines);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 4),
        ...lines.where((l) => l.isNotEmpty).map((l) => Text(l,
            style: const TextStyle(color: Colors.grey, fontSize: 12))),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final OrderStatus status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case OrderStatus.pending:
        color = Colors.orange;
        break;
      case OrderStatus.confirmed:
        color = Colors.blue;
        break;
      case OrderStatus.processing:
        color = Colors.purple;
        break;
      case OrderStatus.outForDelivery:
        color = Colors.teal;
        break;
      case OrderStatus.delivered:
        color = Colors.green;
        break;
      case OrderStatus.cancelled:
        color = Colors.red;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.name.toUpperCase(),
        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 10),
      ),
    );
  }
}

class _PaymentScreenshotCard extends StatelessWidget {
  final String url;
  const _PaymentScreenshotCard({required this.url});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.receipt_long_outlined, size: 14, color: Colors.green),
            const SizedBox(width: 6),
            const Text('Payment Screenshot',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.green)),
            const Spacer(),
            GestureDetector(
              onTap: () => _showFullScreen(context),
              child: const Text('View full',
                  style: TextStyle(color: Color(0xFF1A237E), fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _showFullScreen(context),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              url,
              height: 160,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 80,
                color: Colors.grey[200],
                child: const Center(child: Text('Could not load screenshot')),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showFullScreen(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Image.network(url, fit: BoxFit.contain),
            ),
            Positioned(
              top: 8, right: 8,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
