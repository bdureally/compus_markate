import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_marketplace/features/authentication/domain/authentication_models.dart';
import 'package:campus_marketplace/core/services/api_service.dart';

// All users provider for admin panel (loaded from API)
final allUsersProvider = StateNotifierProvider<AllUsersNotifier, List<AppUser>>((ref) {
  return AllUsersNotifier();
});

class AllUsersNotifier extends StateNotifier<List<AppUser>> {
  AllUsersNotifier() : super([]) {
    // Don't auto-load — admin screen will trigger load
  }

  Future<void> loadUsers() async {
    try {
      final data = await ApiService.getAllUsers();
      final users = (data['users'] as List)
          .map((u) => AppUser(
                id: u['id'],
                name: u['name'],
                email: u['email'],
                role: _parseRole(u['role']),
                status: _parseStatus(u['status']),
                profileImage: u['profile_image'],
                university: u['university_name'],
                phone: u['phone'],
              ))
          .toList();
      state = users;
    } catch (_) {}
  }

  Future<void> updateStatus(String userId, UserStatus status) async {
    final statusStr = status.name; // 'active', 'suspended', 'pending'
    await ApiService.updateUserStatus(userId, statusStr);
    state = [
      for (final u in state)
        if (u.id == userId) u.copyWith(status: status) else u,
    ];
  }

  Future<void> deleteUser(String userId) async {
    await ApiService.deleteUser(userId);
    state = state.where((u) => u.id != userId).toList();
  }

  UserRole _parseRole(String r) {
    switch (r) {
      case 'merchant': return UserRole.merchant;
      case 'admin': return UserRole.admin;
      default: return UserRole.student;
    }
  }

  UserStatus _parseStatus(String s) {
    switch (s) {
      case 'suspended': return UserStatus.suspended;
      case 'pending': return UserStatus.pending;
      default: return UserStatus.active;
    }
  }
}

// Auth state
final authProvider = StateNotifierProvider<AuthNotifier, AppUser?>((ref) {
  return AuthNotifier();
});

// Loading state for login/register
final authLoadingProvider = StateProvider<bool>((ref) => false);
final authErrorProvider = StateProvider<String?>((ref) => null);

class AuthNotifier extends StateNotifier<AppUser?> {
  AuthNotifier() : super(null) {
    _restoreSession();
  }

  // Try to restore session from saved token
  Future<void> _restoreSession() async {
    try {
      final token = await ApiService.getToken();
      if (token == null) return;
      final data = await ApiService.getMe();
      state = _userFromJson(data['user']);
    } catch (_) {
      await ApiService.deleteToken();
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      final data = await ApiService.login(email, password);
      await ApiService.saveToken(data['token']);
      state = _userFromJson(data['user']);
      return true;
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String role,
    String? universityName,
    String? phone,
  }) async {
    try {
      final data = await ApiService.register(
        name: name,
        email: email,
        password: password,
        role: role,
        universityName: universityName,
        phone: phone,
      );
      await ApiService.saveToken(data['token']);
      state = _userFromJson(data['user']);
      return true;
    } catch (e) {
      rethrow;
    }
  }

  void updateProfile({String? name, String? phone, String? university, String? profileImage}) {
    if (state == null) return;
    state = state!.copyWith(
      name: name,
      phone: phone,
      university: university,
      profileImage: profileImage,
    );
  }

  Future<void> logout() async {
    await ApiService.deleteToken();
    state = null;
  }

  AppUser _userFromJson(Map<String, dynamic> u) {
    return AppUser(
      id: u['id'],
      name: u['name'],
      email: u['email'],
      role: _parseRole(u['role']),
      status: _parseStatus(u['status'] ?? 'active'),
      profileImage: u['profile_image'],
      university: u['university_name'],
      phone: u['phone'],
    );
  }

  UserRole _parseRole(String r) {
    switch (r) {
      case 'merchant': return UserRole.merchant;
      case 'admin': return UserRole.admin;
      default: return UserRole.student;
    }
  }

  UserStatus _parseStatus(String s) {
    switch (s) {
      case 'suspended': return UserStatus.suspended;
      case 'pending': return UserStatus.pending;
      default: return UserStatus.active;
    }
  }
}
