import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/network/dto/app_user.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@singleton
class UserService {
  SharedPreferences? _prefs;
  static const String _userTypeKey = 'user_type';
  static const String _userIdKey = 'user_id';
  static const String _userEmailKey = 'user_email';
  static const String _userNameKey = 'user_name';
  static const String _userCreatedAtKey = 'user_created_at';

  final FicsDao _db;
  final SyncService _syncService;
  final SupabaseClient _supabase;

  final currentUser = ValueNotifier<AppUser?>(null);

  UserService(this._db, this._syncService, this._supabase);

  @factoryMethod
  static Future<UserService> create(
    FicsDao db,
    SyncService syncService,
    SupabaseClient supabase,
  ) async {
    final instance = UserService(db, syncService, supabase);
    await instance.initialize();
    return instance;
  }

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    await _loadPersistedUser();
  }

  Future<void> _loadPersistedUser() async {
    final userType = _prefs?.getString(_userTypeKey);

    if (userType == null) {
      currentUser.value = null;
      return;
    }

    if (userType == 'offline') {
      currentUser.value = .createOfflineUser();
    } else if (userType == 'online') {
      final userId = _prefs?.getString(_userIdKey);
      final email = _prefs?.getString(_userEmailKey) ?? '';
      final name = _prefs?.getString(_userNameKey);
      final createdAtStr = _prefs?.getString(_userCreatedAtKey);

      if (userId != null && createdAtStr != null) {
        final createdAt = DateTime.tryParse(createdAtStr) ?? .now();
        currentUser.value = AppUser(
          id: userId,
          email: email,
          name: name,
          createdAt: createdAt,
          type: .online,
        );
      }
    }
  }

  Future<void> loginWithSupabaseUser() async {
    final supabaseUser = _supabase.auth.currentUser;
    if (supabaseUser == null) {
      throw Exception('No Supabase user found');
    }

    final AppUser user = .fromSupabaseUser(supabaseUser);

    final previousUser = currentUser.value;
    final switchedAccount = previousUser?.isOnline == true && previousUser!.id != user.id;
    if (switchedAccount) {
      _syncService.abortInFlightSync();
      await _db.deleteAllFics();
      await _syncService.clearSyncState();
    }

    await _persistUser(user);
    currentUser.value = user;
  }

  Future<void> loginAsOfflineUser() async {
    final AppUser user = .createOfflineUser();
    await _persistUser(user);
    currentUser.value = user;
  }

  Future<void> logout() async {
    if (currentUser.value?.isOnline == true) {
      await _supabase.auth.signOut();
    }

    _syncService.abortInFlightSync();
    currentUser.value = null;
    await _clearPersistedUser();
    await _db.deleteAllFics();
    await _syncService.clearSyncState();
  }

  Future<void> _persistUser(AppUser user) async {
    await _prefs?.setString(_userTypeKey, user.type.name);
    await _prefs?.setString(_userIdKey, user.id);
    await _prefs?.setString(_userEmailKey, user.email);
    if (user.name != null) {
      await _prefs?.setString(_userNameKey, user.name!);
    }
    await _prefs?.setString(_userCreatedAtKey, user.createdAt.toIso8601String());
  }

  Future<void> _clearPersistedUser() async {
    await _prefs?.remove(_userTypeKey);
    await _prefs?.remove(_userIdKey);
    await _prefs?.remove(_userEmailKey);
    await _prefs?.remove(_userNameKey);
    await _prefs?.remove(_userCreatedAtKey);
  }
}
