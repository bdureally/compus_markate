import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:campus_marketplace/core/providers/product_store.dart';
import 'package:campus_marketplace/features/orders/presentation/providers/order_providers.dart';
import 'package:campus_marketplace/features/orders/domain/order_entities.dart';
import 'package:campus_marketplace/features/authentication/presentation/providers/auth_provider.dart';

class MerchantDashboard extends ConsumerWidget {
  final void Function(int index)? onNavigate;
  const MerchantDashboard({super.key, this.onNavigate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final allProducts = ref.watch(globalProductsProvider);
    final products = allProducts.where((p) => p.merchantId == (user?.id ?? 'm1')).toList();
    final orders = ref.watch(orderProvider);

    final pendingOrders = orders.where((o) => o.status == OrderStatus.pending).length;
    final deliveredOrders = orders.where((o) => o.status == OrderStatus.delivered).length;
    final totalRevenue = orders
        .where((o) => o.status == OrderStatus.delivered)
        .fold<double>(0, (sum, o) => sum + o.totalAmount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Merchant Dashboard'),
        actions: [
          IconButton(icon: const Icon(Icons.help_outline), onPressed: () {}),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/add-product'),
        icon: const Icon(Icons.add),
        label: const Text('Post Product'),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Merchant header card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1A237E), Color(0xFF283593)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white24,
                    child: Icon(Icons.store, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? 'My Store',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        const Row(
                          children: [
                            Icon(Icons.verified, color: Colors.greenAccent, size: 14),
                            SizedBox(width: 4),
                            Text('Verified Merchant',
                                style: TextStyle(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.greenAccent.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('Active',
                        style: TextStyle(
                            color: Colors.greenAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 11)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text('Performance',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
              children: [
                _StatCard(
                  'Revenue',
                  'ETB ${totalRevenue.toStringAsFixed(0)}',
                  Icons.payments_outlined,
                  Colors.green,
                  onTap: () => onNavigate?.call(2), // Orders tab
                ),
                _StatCard(
                  'Orders',
                  '${orders.length}',
                  Icons.shopping_bag_outlined,
                  Colors.blue,
                  onTap: () => onNavigate?.call(2), // Orders tab
                ),
                _StatCard(
                  'Products',
                  '${products.length}',
                  Icons.inventory_2_outlined,
                  Colors.orange,
                  onTap: () => onNavigate?.call(1), // Products tab
                ),
                _StatCard(
                  'Pending',
                  '$pendingOrders',
                  Icons.pending_outlined,
                  Colors.red,
                  onTap: () => onNavigate?.call(2), // Orders tab
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Recent Orders',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                if (orders.isNotEmpty)
                  TextButton(
                    onPressed: () => onNavigate?.call(2),
                    child: const Text('See all'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (orders.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No orders yet', style: TextStyle(color: Colors.grey)),
                ),
              )
            else
              ...orders.take(3).map((order) => _RecentOrderTile(
                    order: order,
                    onTap: () => onNavigate?.call(2),
                  )),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  const _StatCard(this.title, this.value, this.icon, this.color, {this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    maxLines: 1),
              ),
              const SizedBox(height: 2),
              Text(title,
                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentOrderTile extends StatelessWidget {
  final Order order;
  final VoidCallback? onTap;
  const _RecentOrderTile({required this.order, this.onTap});

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    switch (order.status) {
      case OrderStatus.pending:
        statusColor = Colors.orange;
        break;
      case OrderStatus.confirmed:
        statusColor = Colors.blue;
        break;
      case OrderStatus.delivered:
        statusColor = Colors.green;
        break;
      default:
        statusColor = Colors.grey;
    }

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: statusColor.withOpacity(0.1),
        child: Icon(Icons.receipt_outlined, color: statusColor, size: 20),
      ),
      title: Text(
        order.studentName,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Text(
        '${order.items.length} item(s) · ETB ${order.totalAmount}',
        style: const TextStyle(fontSize: 12),
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: statusColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          order.status.name.toUpperCase(),
          style: TextStyle(
              color: statusColor, fontWeight: FontWeight.bold, fontSize: 10),
        ),
      ),
    );
  }
}
