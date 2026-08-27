import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_marketplace/features/orders/presentation/providers/order_providers.dart';
import 'package:campus_marketplace/features/orders/domain/order_entities.dart';
import 'package:campus_marketplace/core/providers/notification_provider.dart';
import 'dashboard_screen.dart';
import 'product_list_screen.dart';
import 'package:campus_marketplace/features/orders/presentation/screens/merchant_orders_screen.dart';
import 'package:campus_marketplace/features/authentication/presentation/screens/profile_screen.dart';

class MerchantNavWrapper extends ConsumerStatefulWidget {
  const MerchantNavWrapper({super.key});

  @override
  ConsumerState<MerchantNavWrapper> createState() => _MerchantNavWrapperState();
}

class _MerchantNavWrapperState extends ConsumerState<MerchantNavWrapper> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(orderProvider.notifier).refresh();
      await ref.read(notificationProvider.notifier).refresh();
    });
  }

  List<Widget> get _screens => [
    MerchantDashboard(onNavigate: (i) => setState(() => _selectedIndex = i)),
    const MerchantProductList(),
    const MerchantOrdersScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(orderProvider);
    final pendingCount = orders.where((o) => o.status == OrderStatus.pending).length;

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          const NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Products',
          ),
          NavigationDestination(
            icon: pendingCount > 0
                ? Badge.count(count: pendingCount, child: const Icon(Icons.list_alt_outlined))
                : const Icon(Icons.list_alt_outlined),
            selectedIcon: pendingCount > 0
                ? Badge.count(count: pendingCount, child: const Icon(Icons.list_alt))
                : const Icon(Icons.list_alt),
            label: 'Orders',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
