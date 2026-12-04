import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/environments.dart';
import 'package:ficshelf/core/network/dto/app_user.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@Environment(appEnvironment)
@singleton
class UserService {
  new(
    this._db,
    this._syncService,
    this._supabase,
    this._settings,
    this._metadata,
    this._errorReporter,
  );
  static const String _userTypeKey = 'user_type';
  static const String _userIdKey = 'user_id';
  static const String _userEmailKey = 'user_email';
  static const String _userNameKey = 'user_name';
  static const String _userCreatedAtKey = 'user_created_at';

  final Database _db;
  final SyncService _syncService;
  final SupabaseClient _supabase;
  final Settings _settings;
  final MetadataService _metadata;
  final ErrorReporter _errorReporter;

  final currentUser = ValueNotifier<AppUser?>(null);

  /// The id to sync against, or null when there is no online user.
  ///
  /// Single owner of the "is there an online user" question. Callers that need
  /// to know whether syncing is possible read this instead of re-deriving
  /// [AppUser.isOnline] from [currentUser].
  String? get onlineUserId => currentUser.value?.onlineId;

  @factoryMethod
  static Future<UserService> create(
    Database db,
    SyncService syncService,
    SupabaseClient supabase,
    Settings settings,
    MetadataService metadata,
    ErrorReporter errorReporter,
  ) async {
    final instance = UserService(db, syncService, supabase, settings, metadata, errorReporter);
    await instance.initialize();
    return instance;
  }

  Future<void> initialize() async {
    await _loadPersistedUser();
  }

  Future<void> _loadPersistedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userType = prefs.getString(_userTypeKey);

    if (userType == null) {
      currentUser.value = null;
      return;
    }

    if (userType == 'offline') {
      currentUser.value = .createOfflineUser();
    } else if (userType == 'online') {
      final userId = prefs.getString(_userIdKey);
      final email = prefs.getString(_userEmailKey) ?? '';
      final name = prefs.getString(_userNameKey);
      final createdAtStr = prefs.getString(_userCreatedAtKey);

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

    final user = AppUser.fromSupabaseUser(supabaseUser);

    final previousUser = currentUser.value;
    final switchedAccount = previousUser?.isOnline == true && previousUser!.id != user.id;
    if (switchedAccount) {
      _syncService.abortInFlightSync();
      await _wipeLocalState();
    }

    await _persistUser(user);
    currentUser.value = user;
  }

  Future<void> loginAsOfflineUser() async {
    final user = AppUser.createOfflineUser();
    await _persistUser(user);
    currentUser.value = user;
  }

  Future<void> logout() async {
    if (currentUser.value?.isOnline == true) {
      try {
        await _supabase.auth.signOut();
      } catch (e, stackTrace) {
        _errorReporter.log(e, stackTrace);
      }
    }

    _syncService.abortInFlightSync();
    currentUser.value = null;
    await _clearPersistedUser();
    await _wipeLocalState();
  }

  Future<void> updatePassword(String password) async {
    await _supabase.auth.updateUser(UserAttributes(password: password));
  }

  Future<void> deleteAccount() async {
    await _supabase.rpc<void>('delete_user');
    await logout();
  }

  Future<void> _wipeLocalState() async {
    await _db.clearAllData();
    await _syncService.clearSyncState();
    await _settings.clearIntegrationSecrets();
    _metadata.clearCache();
  }

  Future<void> _persistUser(AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userTypeKey, user.type.name);
    await prefs.setString(_userIdKey, user.id);
    await prefs.setString(_userEmailKey, user.email);
    if (user.name != null) {
      await prefs.setString(_userNameKey, user.name!);
    } else {
      await prefs.remove(_userNameKey);
    }
    await prefs.setString(_userCreatedAtKey, user.createdAt.toIso8601String());
  }

  Future<void> _clearPersistedUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userTypeKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_userEmailKey);
    await prefs.remove(_userNameKey);
    await prefs.remove(_userCreatedAtKey);
  }
}
