import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_marketplace/features/authentication/domain/authentication_models.dart';
import 'package:campus_marketplace/features/authentication/presentation/providers/auth_provider.dart';
import 'package:campus_marketplace/core/services/api_service.dart';

class UserApprovalScreen extends ConsumerStatefulWidget {
  const UserApprovalScreen({super.key});

  @override
  ConsumerState<UserApprovalScreen> createState() => _UserApprovalScreenState();
}

class _UserApprovalScreenState extends ConsumerState<UserApprovalScreen> {
  @override
  void initState() {
    super.initState();
    // Load users from API on screen open
    Future.microtask(() => ref.read(allUsersProvider.notifier).loadUsers());
  }

  @override
  Widget build(BuildContext context) {
    final users = ref.watch(allUsersProvider);
    final students = users.where((u) => u.role == UserRole.student).toList();
    final merchants = users.where((u) => u.role == UserRole.merchant).toList();

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            tabs: [Tab(text: 'Students'), Tab(text: 'Merchants')],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _UserList(users: students),
                _UserList(users: merchants),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UserList extends ConsumerWidget {
  final List<AppUser> users;
  const _UserList({required this.users});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (users.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 60, color: Colors.grey[300]),
            const SizedBox(height: 12),
            const Text('No users found', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(allUsersProvider.notifier).loadUsers(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: users.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) => _UserCard(user: users[index]),
      ),
    );
  }
}

class _UserCard extends ConsumerWidget {
  final AppUser user;
  const _UserCard({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row: avatar + info + status + delete
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0xFF1A237E),
                  backgroundImage: user.profileImage != null
                      ? NetworkImage(user.profileImage!) : null,
                  child: user.profileImage == null
                      ? Text(user.name.substring(0, 1).toUpperCase(),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(user.email,
                          style: const TextStyle(color: Colors.grey, fontSize: 11),
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      if (user.university?.isNotEmpty == true)
                        Text(user.university!,
                            style: const TextStyle(color: Colors.grey, fontSize: 11),
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                _StatusBadge(status: user.status),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                  onPressed: () => _confirmAction(context, ref, 'Delete User',
                      'Permanently delete ${user.name}?',
                      () => _deleteUser(context, ref)),
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
            const Divider(height: 16),
            // Action buttons row
            Row(
              children: [
                if (user.role != UserRole.admin)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _makeAdmin(context, ref),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1A237E),
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        textStyle: const TextStyle(fontSize: 11),
                      ),
                      child: const Text('Make Admin'),
                    ),
                  ),
                if (user.role != UserRole.admin) const SizedBox(width: 6),
                if (user.status == UserStatus.pending)
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _updateStatus(context, ref, UserStatus.active),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        textStyle: const TextStyle(fontSize: 11),
                      ),
                      child: const Text('Approve'),
                    ),
                  ),
                if (user.status == UserStatus.active)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _confirmAction(context, ref, 'Suspend',
                          'Suspend ${user.name}?',
                          () => _updateStatus(context, ref, UserStatus.suspended)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.orange,
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        textStyle: const TextStyle(fontSize: 11),
                      ),
                      child: const Text('Suspend'),
                    ),
                  ),
                if (user.status == UserStatus.suspended)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _updateStatus(context, ref, UserStatus.active),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.green,
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        textStyle: const TextStyle(fontSize: 11),
                      ),
                      child: const Text('Reactivate'),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _makeAdmin(BuildContext context, WidgetRef ref) async {
    _confirmAction(context, ref, 'Make Admin',
        'Give ${user.name} admin privileges?', () async {
      try {
        await ApiService.makeAdmin(user.id);
        await ref.read(allUsersProvider.notifier).loadUsers();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${user.name} is now an admin'), backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
          );
        }
      }
    });
  }

  Future<void> _updateStatus(BuildContext context, WidgetRef ref, UserStatus status) async {
    try {
      await ref.read(allUsersProvider.notifier).updateStatus(user.id, status);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${user.name} status updated to ${status.name}'),
            backgroundColor: status == UserStatus.active ? Colors.green : Colors.orange,
          ),
        );
      }
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _deleteUser(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(allUsersProvider.notifier).deleteUser(user.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User deleted'), backgroundColor: Colors.red),
        );
      }
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _confirmAction(BuildContext context, WidgetRef ref, String title,
      String message, VoidCallback onConfirm) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () { Navigator.pop(ctx); onConfirm(); },
            style: ElevatedButton.styleFrom(
              backgroundColor: title.contains('Delete') ? Colors.red : null,
              minimumSize: const Size(0, 36),
            ),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final UserStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;
    switch (status) {
      case UserStatus.active:   color = Colors.green;  label = 'Active';    break;
      case UserStatus.pending:  color = Colors.orange; label = 'Pending';   break;
      case UserStatus.suspended: color = Colors.red;   label = 'Suspended'; break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11)),
    );
  }
}
