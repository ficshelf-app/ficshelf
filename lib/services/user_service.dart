import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:ficshelf/models/app_user.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:signals_hooks/signals_hooks.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// User state signal
final currentUser = signal<AppUser?>(null);

// Hook to access the user signal (returns the signal itself for reactive updates)
FlutterSignal<AppUser?> useCurrentUser() => useExistingSignal(currentUser);

// Convenience getter for backward compatibility
bool get isLoggedIn => currentUser.value != null;

class UserService {
  UserService._();

  static final UserService _instance = ._();

  factory UserService() => _instance;
  SharedPreferences? _prefs;
  static const String _userTypeKey = 'user_type';
  static const String _userIdKey = 'user_id';
  static const String _userEmailKey = 'user_email';
  static const String _userNameKey = 'user_name';
  static const String _userCreatedAtKey = 'user_created_at';

  static final _db = useDb();
  static final _syncService = useSyncService();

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
    final supabaseUser = Supabase.instance.client.auth.currentUser;
    if (supabaseUser == null) {
      throw Exception('No Supabase user found');
    }

    final AppUser user = .fromSupabaseUser(supabaseUser);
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
      await Supabase.instance.client.auth.signOut();
    }

    await _clearPersistedUser();
    await _db.deleteAllFics();
    await _syncService.clearSyncState();
    currentUser.value = null;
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
