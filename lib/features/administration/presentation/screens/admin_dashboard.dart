import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_marketplace/features/orders/presentation/providers/order_providers.dart';
import 'package:campus_marketplace/features/authentication/presentation/providers/auth_provider.dart';
import 'package:campus_marketplace/features/orders/domain/order_entities.dart';

class AdminDashboard extends ConsumerWidget {
  final void Function(int index)? onNavigate;
  const AdminDashboard({super.key, this.onNavigate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(orderProvider);
    final users = ref.watch(allUsersProvider);

    // Load users from API if empty
    if (users.isEmpty) {
      Future.microtask(() => ref.read(allUsersProvider.notifier).loadUsers());
    }
    final students = users.where((u) => u.role.name == 'student').length;
    final merchants = users.where((u) => u.role.name == 'merchant').length;
    final pendingOrders = orders.where((o) => o.status == OrderStatus.pending).length;
    final deliveredOrders = orders.where((o) => o.status == OrderStatus.delivered).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // System health card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1A237E), Color(0xFF283593)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('System Overview',
                    style: TextStyle(
                        color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                const Text('Platform Health',
                    style: TextStyle(
                        color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _HealthStat('Uptime', '99.9%', Colors.greenAccent),
                    _HealthStat('Response', '140ms', Colors.greenAccent),
                    _HealthStat('Active Orders', '$pendingOrders', Colors.orangeAccent),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text('Platform Stats',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          // Clickable stat cards
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
              children: [
                _StatCard(
                  'Students',
                  '$students',
                  Icons.school_outlined,
                  Colors.blue,
                  onTap: () => onNavigate?.call(1),
                ),
                _StatCard(
                  'Merchants',
                  '$merchants',
                  Icons.store_outlined,
                  Colors.green,
                  onTap: () => onNavigate?.call(1),
                ),
                _StatCard(
                  'Total Orders',
                  '${orders.length}',
                  Icons.receipt_long_outlined,
                  Colors.orange,
                  badgeCount: pendingOrders,
                  onTap: () => onNavigate?.call(3),
                ),
                _StatCard(
                  'Delivered',
                  '$deliveredOrders',
                  Icons.check_circle_outline,
                  Colors.teal,
                  onTap: () => onNavigate?.call(3),
                ),
              ],
            ),
          const SizedBox(height: 24),
          const Text('Recent Alerts',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          _AlertTile(
            'New Merchant Verification Pending',
            '2 hours ago',
            Icons.warning_amber_rounded,
            Colors.orange,
            onTap: () => onNavigate?.call(1),
          ),
          _AlertTile(
            '${orders.where((o) => o.status == OrderStatus.pending).length} orders awaiting confirmation',
            'Now',
            Icons.info_outline,
            Colors.blue,
            onTap: () => onNavigate?.call(3),
          ),
          _AlertTile(
            'System backup completed',
            '6 hours ago',
            Icons.backup_outlined,
            Colors.green,
          ),
        ],
      ),
    );
  }
}

class _HealthStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _HealthStat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)),
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final int? badgeCount;
  const _StatCard(this.title, this.value, this.icon, this.color, {this.onTap, this.badgeCount});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            Padding(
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
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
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
            if (badgeCount != null && badgeCount! > 0)
              Positioned(
                top: 4,
                right: 4,
                child: Badge.count(count: badgeCount!),
              ),
          ],
        ),
      ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  final String title;
  final String time;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  const _AlertTile(this.title, this.time, this.icon, this.color, {this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title, style: const TextStyle(fontSize: 13)),
      subtitle: Text(time, style: const TextStyle(fontSize: 11)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 12),
      onTap: onTap,
    );
  }
}
