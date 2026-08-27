import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_marketplace/core/services/api_service.dart';
import 'package:campus_marketplace/features/authentication/presentation/providers/auth_provider.dart';

class AppNotification {
  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;
  final String? orderId;

  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.isRead = false,
    this.orderId,
  });

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        title: title,
        body: body,
        createdAt: createdAt,
        isRead: isRead ?? this.isRead,
        orderId: orderId,
      );
}

final notificationProvider =
    StateNotifierProvider<NotificationNotifier, List<AppNotification>>((ref) {
  return NotificationNotifier(ref);
});

final unreadCountProvider = Provider<int>((ref) {
  return ref.watch(notificationProvider).where((n) => !n.isRead).length;
});

class NotificationNotifier extends StateNotifier<List<AppNotification>> {
  final Ref _ref;
  NotificationNotifier(this._ref) : super([]) {
    _load();
  }

  bool get _isLoggedIn => _ref.read(authProvider) != null;

  Future<void> _load() async {
    if (!_isLoggedIn) return;
    try {
      final data = await ApiService.getNotifications();
      final list = (data['notifications'] as List).map((n) => AppNotification(
            id: n['id'],
            title: _titleFromMessage(n['message']),
            body: n['message'],
            createdAt: DateTime.parse(n['created_at']),
            isRead: n['is_read'] == true,
            orderId: n['order_id'],
          )).toList();
      state = list;
    } catch (_) {}
  }

  Future<void> refresh() => _load();

  // Add a local notification (also persisted via order creation on backend)
  void addNotification({required String title, required String body, String? orderId}) {
    state = [
      AppNotification(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        body: body,
        createdAt: DateTime.now(),
        orderId: orderId,
      ),
      ...state,
    ];
  }

  Future<void> markAsRead(String id) async {
    state = [for (final n in state) if (n.id == id) n.copyWith(isRead: true) else n];
    try {
      await ApiService.markNotificationRead(id);
    } catch (_) {}
  }

  Future<void> markAllAsRead() async {
    state = state.map((n) => n.copyWith(isRead: true)).toList();
    try {
      await ApiService.markAllNotificationsRead();
    } catch (_) {}
  }

  String _titleFromMessage(String msg) {
    if (msg.toLowerCase().contains('placed')) return 'Order Placed';
    if (msg.toLowerCase().contains('confirmed')) return 'Order Confirmed';
    if (msg.toLowerCase().contains('delivery')) return 'Out for Delivery';
    if (msg.toLowerCase().contains('delivered')) return 'Order Delivered';
    if (msg.toLowerCase().contains('cancelled') || msg.toLowerCase().contains('rejected')) return 'Order Update';
    if (msg.toLowerCase().contains('status')) return 'Account Update';
    if (msg.toLowerCase().contains('new order')) return 'New Order';
    return 'Notification';
  }
}
