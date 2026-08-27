import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:campus_marketplace/features/authentication/presentation/screens/splash_screen.dart';
import 'package:campus_marketplace/features/authentication/presentation/screens/landing_screen.dart';
import 'package:campus_marketplace/features/authentication/presentation/screens/login_screen.dart';
import 'package:campus_marketplace/features/authentication/presentation/screens/register_screen.dart';
import 'package:campus_marketplace/features/marketplace/presentation/screens/student_nav_wrapper.dart';
import 'package:campus_marketplace/features/merchant/presentation/screens/merchant_nav_wrapper.dart';
import 'package:campus_marketplace/features/administration/presentation/screens/admin_nav_wrapper.dart';
import 'package:campus_marketplace/features/shopping_cart/presentation/screens/cart_screen.dart';
import 'package:campus_marketplace/features/shopping_cart/presentation/screens/checkout_screen.dart';
import 'package:campus_marketplace/features/merchant/presentation/screens/add_product_screen.dart';
import 'package:campus_marketplace/features/notifications/presentation/screens/notifications_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'root');

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashWrapper(),
    ),
    GoRoute(
      path: '/landing',
      builder: (context, state) => const LandingScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/student',
      builder: (context, state) => const StudentNavWrapper(),
    ),
    GoRoute(
      path: '/merchant',
      builder: (context, state) => const MerchantNavWrapper(),
    ),
    GoRoute(
      path: '/admin',
      builder: (context, state) => const AdminNavWrapper(),
    ),
    GoRoute(
      path: '/cart',
      builder: (context, state) => const CartScreen(),
    ),
    GoRoute(
      path: '/checkout',
      builder: (context, state) => const CheckoutScreen(),
    ),
    GoRoute(
      path: '/add-product',
      builder: (context, state) => const AddProductScreen(),
    ),
    GoRoute(
      path: '/notifications',
      builder: (context, state) => const NotificationsScreen(),
    ),
  ],
);
