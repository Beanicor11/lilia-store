class StoreProfile {
  const StoreProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.active,
    this.username,
  });

  final String id;
  final String email;
  final String fullName;
  final String role;
  final bool active;
  final String? username;

  bool get isOwner => role == 'owner';
  bool get isManager => role == 'manager';

  factory StoreProfile.fromJson(Map<String, dynamic> json) {
    return StoreProfile(
      id: json['id'] as String,
      email: (json['email'] as String?) ?? '',
      fullName: (json['full_name'] as String?) ?? '',
      role: (json['role'] as String?) ?? 'manager',
      active: (json['active'] as bool?) ?? true,
      username: json['username'] as String?,
    );
  }
}
