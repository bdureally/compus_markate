import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_marketplace/features/marketplace/presentation/screens/home_screen.dart';
import 'package:campus_marketplace/features/marketplace/presentation/screens/search_screen.dart';
import 'package:campus_marketplace/features/marketplace/presentation/screens/favorites_screen.dart';
import 'package:campus_marketplace/features/orders/presentation/screens/student_orders_screen.dart';
import 'package:campus_marketplace/features/authentication/presentation/screens/profile_screen.dart';
import 'package:campus_marketplace/features/shopping_cart/presentation/providers/cart_provider.dart';
import 'package:campus_marketplace/features/marketplace/presentation/providers/favorites_provider.dart';
import 'package:campus_marketplace/features/orders/presentation/providers/order_providers.dart';
import 'package:campus_marketplace/core/providers/notification_provider.dart';

class StudentNavWrapper extends ConsumerStatefulWidget {
  const StudentNavWrapper({super.key});

  @override
  ConsumerState<StudentNavWrapper> createState() => _StudentNavWrapperState();
}

class _StudentNavWrapperState extends ConsumerState<StudentNavWrapper> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    // Load all data from API after login
    Future.microtask(() async {
      await ref.read(favoritesProvider.notifier).load();
      await ref.read(orderProvider.notifier).refresh();
      await ref.read(notificationProvider.notifier).refresh();
    });
  }

  final List<Widget> _screens = [
    const HomeScreen(),
    const SearchScreen(),
    const FavoritesScreen(),
    const StudentOrdersScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final cartCount = ref.watch(cartProvider)
        .fold<int>(0, (sum, item) => sum + item.quantity);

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
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Icons.search),
            label: 'Explore',
          ),
          const NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Wishlist',
          ),
          const NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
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
