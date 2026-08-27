enum UserRole { student, merchant, admin }

enum UserStatus { active, pending, suspended }

class AppUser {
  final String id;
  final String name;
  final String email;
  final UserRole role;
  final UserStatus status;
  final String? profileImage;
  final String? university;
  final String? phone;

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.status = UserStatus.active,
    this.profileImage,
    this.university,
    this.phone,
  });

  AppUser copyWith({
    String? name,
    String? email,
    String? profileImage,
    String? university,
    String? phone,
    UserStatus? status,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role,
      status: status ?? this.status,
      profileImage: profileImage ?? this.profileImage,
      university: university ?? this.university,
      phone: phone ?? this.phone,
    );
  }
}
