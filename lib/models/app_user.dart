enum UserType {
  online,
  offline,
}

class AppUser {
  final String id;
  final String email;
  final String? name;
  final DateTime createdAt;
  final UserType type;

  AppUser({
    required this.id,
    required this.email,
    this.name,
    required this.createdAt,
    required this.type,
  });

  AppUser copyWith({
    String? id,
    String? email,
    String? name,
    DateTime? createdAt,
    UserType? type,
  }) {
    return AppUser(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      type: type ?? this.type,
    );
  }

  bool get isOnline => type == .online;
  bool get isOffline => type == .offline;

  static AppUser createOfflineUser() {
    return AppUser(
      id: 'offline-user',
      email: 'offline@ficshelf.local',
      name: 'Offline User',
      createdAt: .now(),
      type: .offline,
    );
  }

  static AppUser fromSupabaseUser(dynamic supabaseUser) {
    return AppUser(
      id: supabaseUser.id,
      email: supabaseUser.email ?? '',
      name: supabaseUser.userMetadata?['name'],
      createdAt: DateTime.tryParse(supabaseUser.createdAt) ?? DateTime.now(),
      type: .online,
    );
  }
}
