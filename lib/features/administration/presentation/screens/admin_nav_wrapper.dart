import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'admin_dashboard.dart';
import 'user_approval_screen.dart';
import 'admin_products_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_delivery_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_marketplace/features/orders/presentation/providers/order_providers.dart';
import 'package:campus_marketplace/features/orders/domain/order_entities.dart';
import 'package:campus_marketplace/features/authentication/presentation/screens/profile_screen.dart';
import 'package:campus_marketplace/features/authentication/presentation/providers/auth_provider.dart';

class AdminNavWrapper extends ConsumerStatefulWidget {
  const AdminNavWrapper({super.key});
 
  @override
  ConsumerState<AdminNavWrapper> createState() => _AdminNavWrapperState();
}
 
class _AdminNavWrapperState extends ConsumerState<AdminNavWrapper> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(orderProvider.notifier).refresh();
      ref.read(allUsersProvider.notifier).loadUsers();
    });
  }

  List<Widget> get _screens => [
    AdminDashboard(onNavigate: (i) => setState(() => _selectedIndex = i)),
    const UserApprovalScreen(),
    const AdminProductsScreen(),
    const AdminOrdersScreen(),
    const AdminDeliveryScreen(),
    const ProfileScreen(),
  ];

  final List<(IconData, IconData, String)> _navItems = [
    (Icons.dashboard_outlined, Icons.dashboard, 'Dashboard'),
    (Icons.people_outline, Icons.people, 'Users'),
    (Icons.inventory_2_outlined, Icons.inventory_2, 'Products'),
    (Icons.receipt_long_outlined, Icons.receipt_long, 'Orders'),
    (Icons.local_shipping_outlined, Icons.local_shipping, 'Delivery'),
    (Icons.person_outline, Icons.person, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(orderProvider);
    final pendingCount = orders.where((o) => o.status == OrderStatus.pending).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Console'),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
      ),
      drawer: _buildDrawer(context, pendingCount),
      body: _screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: _navItems.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          final isOrders = item.$3 == 'Orders';
          
          Widget icon = Icon(item.$1);
          Widget selectedIcon = Icon(item.$2);

          if (isOrders && pendingCount > 0) {
            icon = Badge.count(count: pendingCount, child: icon);
            selectedIcon = Badge.count(count: pendingCount, child: selectedIcon);
          }

          return NavigationDestination(
            icon: icon,
            selectedIcon: selectedIcon,
            label: item.$3,
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context, int pendingCount) {
    return Drawer(
      child: Column(
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Color(0xFF1A237E)),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white24,
                    child: Icon(Icons.admin_panel_settings, color: Colors.white, size: 30),
                  ),
                  SizedBox(height: 8),
                  Text('Admin Console',
                      style: TextStyle(
                          color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('Campus Marketplace',
                      style: TextStyle(color: Colors.white60, fontSize: 12)),
                ],
              ),
            ),
          ),
          ..._navItems.asMap().entries.map((e) => ListTile(
                leading: _buildDrawerIcon(e.key, e.value, pendingCount),
                title: Text(
                  e.value.$3,
                  style: TextStyle(
                    color: _selectedIndex == e.key ? const Color(0xFF1A237E) : null,
                    fontWeight: _selectedIndex == e.key ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                selected: _selectedIndex == e.key,
                onTap: () {
                  setState(() => _selectedIndex = e.key);
                  Navigator.pop(context);
                },
              )),
          const Spacer(),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Logout', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            onTap: () => context.go('/login'),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildDrawerIcon(int index, (IconData, IconData, String) item, int pendingCount) {
    final isSelected = _selectedIndex == index;
    final isOrders = item.$3 == 'Orders';
    
    Widget icon = Icon(
      isSelected ? item.$2 : item.$1,
      color: isSelected ? const Color(0xFF1A237E) : Colors.grey,
    );

    if (isOrders && pendingCount > 0) {
      return Badge.count(count: pendingCount, child: icon);
    }
    return icon;
  }
}
