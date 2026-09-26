import 'package:ficshelf/core/network/dto/json_converters.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_user.freezed.dart';
part 'app_user.g.dart';

enum UserType { online, offline }

@freezed
abstract class AppUser with _$AppUser {
  const AppUser._();

  const factory AppUser({
    required String id,
    required String email,
    String? name,
    @JsonKey(fromJson: dateTimeFromJson, toJson: dateTimeToJson) required DateTime createdAt,
    required UserType type,
  }) = _AppUser;

  factory AppUser.fromJson(Map<String, dynamic> json) => _$AppUserFromJson(json);

  bool get isOnline => type == .online;
  bool get isOffline => type == .offline;

  /// The id to sync against, or null when this user cannot sync.
  String? get onlineId => isOnline ? id : null;

  static AppUser createOfflineUser() {
    return AppUser(
      id: 'offline-user',
      email: 'offline@ficshelf.local',
      name: 'Offline User',
      createdAt: .now().toUtc(),
      type: .offline,
    );
  }

  static AppUser fromSupabaseUser(dynamic supabaseUser) {
    return AppUser(
      id: supabaseUser.id,
      email: supabaseUser.email ?? '',
      name: supabaseUser.userMetadata?['name'] as String?,
      createdAt: DateTime.tryParse(supabaseUser.createdAt) ?? DateTime.now(),
      type: .online,
    );
  }
}
