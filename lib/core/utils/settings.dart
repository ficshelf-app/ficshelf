import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class SecureSettingsStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureSettingsStore implements SecureSettingsStore {
  new([
    this._storage = const FlutterSecureStorage(
      iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
    ),
  ]);
  final FlutterSecureStorage _storage;
  late final Future<void> _migrated = _migrateKeychainAccessibility();

  // Reads filter on accessibility, so items saved with the old default
  // (unlocked) are invisible to _storage until they are re-written.
  Future<void> _migrateKeychainAccessibility() async {
    if (kIsWeb || !Platform.isIOS) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_keychainMigratedKey) ?? false) return;
      const legacyStorage = FlutterSecureStorage();
      final legacyItems = await legacyStorage.readAll();
      for (final MapEntry(:key, :value) in legacyItems.entries) {
        await _storage.delete(key: key);
        try {
          await _storage.write(key: key, value: value);
        } catch (_) {
          await legacyStorage.write(key: key, value: value);
          rethrow;
        }
      }
      await prefs.setBool(_keychainMigratedKey, true);
    } catch (error, stackTrace) {
      debugPrint('[settings] keychain migration failed: $error\n$stackTrace');
    }
  }

  @override
  Future<void> delete(String key) async {
    await _migrated;
    await _storage.delete(key: key);
  }

  @override
  Future<String?> read(String key) async {
    await _migrated;
    return await _storage.read(key: key);
  }

  @override
  Future<void> write(String key, String value) async {
    await _migrated;
    await _storage.write(key: key, value: value);
  }
}

class SharedPreferencesSecureSettingsStore implements SecureSettingsStore {
  const new();

  String _storageKey(String key) => 'secure.$key';

  @override
  Future<void> delete(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey(key));
  }

  @override
  Future<String?> read(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_storageKey(key));
  }

  @override
  Future<void> write(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey(key), value);
  }
}

class Settings {
  new({LocalAuthentication? localAuth, SecureSettingsStore? secureStore})
    : localAuth = localAuth ?? LocalAuthentication(),
      _secureStore =
          secureStore ??
          (kIsWeb ? const SharedPreferencesSecureSettingsStore() : FlutterSecureSettingsStore());
  final ValueNotifier<bool> biometricsEnabled = ValueNotifier(false);
  final ValueNotifier<bool> biometricsAvailable = ValueNotifier(false);
  final ValueNotifier<bool> isUnlocked = ValueNotifier(false);
  final ValueNotifier<bool> hasBookFusionApiKey = ValueNotifier(false);
  final ValueNotifier<bool> hasAo3SessionToken = ValueNotifier(false);
  final ValueNotifier<bool> hasAo3Credentials = ValueNotifier(false);
  final ao3Username = ValueNotifier<String?>(null);
  final ValueNotifier<bool> fichubEnabled = ValueNotifier(true);
  final ValueNotifier<bool> raceSources = ValueNotifier(true);
  final ValueNotifier<bool> checkOngoingFics = ValueNotifier(false);
  final ValueNotifier<bool> refreshWifiOnly = ValueNotifier(true);
  final ValueNotifier<bool> personalProjectNoticeDismissed = ValueNotifier(false);
  final ValueNotifier<bool> androidAppNoticeDismissed = ValueNotifier(false);
  final ValueNotifier<int> wrappedDismissedYear = ValueNotifier(0);
  final ValueNotifier<bool> hasFfnSession = ValueNotifier(false);
  final ffnAccount = ValueNotifier<String?>(null);

  bool biometricsDisabledAtStartup = false;

  final LocalAuthentication localAuth;
  final SecureSettingsStore _secureStore;
  SharedPreferences? _settingsPrefs;
  final _disposers = <VoidCallback>[];

  static Future<Settings> create({bool checkBiometrics = true}) async {
    final service = Settings();
    await service.initialize(checkBiometrics: checkBiometrics);
    return service;
  }

  Future<void> initialize({bool checkBiometrics = true}) async {
    _settingsPrefs = await SharedPreferences.getInstance();

    _persist(biometricsEnabled, 'biometricsEnabled', false);
    _persist(fichubEnabled, 'fichubEnabled', true);
    _persist(raceSources, 'raceSources', true);
    _persist(checkOngoingFics, 'checkOngoingFics', false);
    _persist(refreshWifiOnly, 'refreshWifiOnly', true);
    _persist(personalProjectNoticeDismissed, 'personalProjectNoticeDismissed', false);
    _persist(androidAppNoticeDismissed, 'androidAppNoticeDismissed', false);
    _persistInt(wrappedDismissedYear, 'wrappedDismissedYear');
    biometricsEnabled.addListener(_unlockWhenBiometricsDisabled);
    _disposers.add(() => biometricsEnabled.removeListener(_unlockWhenBiometricsDisabled));

    if (checkBiometrics && !kIsWeb) {
      biometricsAvailable.value = await localAuth.isDeviceSupported();
    }
    await _loadIntegrationSettings();

    if (checkBiometrics && !biometricsAvailable.value && biometricsEnabled.value) {
      biometricsEnabled.value = false;
      biometricsDisabledAtStartup = true;
    }
    isUnlocked.value = !biometricsEnabled.value;
  }

  Future<String?> readBookFusionApiKey() => _secureStore.read(_bookFusionApiKey);

  Future<void> saveBookFusionApiKey(String apiKey) async {
    final trimmedApiKey = apiKey.trim();
    if (trimmedApiKey.isEmpty) {
      await clearBookFusionApiKey();
      return;
    }

    await _secureStore.write(_bookFusionApiKey, trimmedApiKey);
    hasBookFusionApiKey.value = true;
  }

  Future<void> clearBookFusionApiKey() async {
    await _secureStore.delete(_bookFusionApiKey);
    hasBookFusionApiKey.value = false;
  }

  Future<String?> readAo3Session() => _secureStore.read(_ao3Session);

  Future<({String username, String password})?> readAo3Credentials() async {
    final user = await _secureStore.read(_ao3Username);
    final pass = await _secureStore.read(_ao3Password);
    if (user != null && user.isNotEmpty && pass != null && pass.isNotEmpty) {
      return (username: user, password: pass);
    }
    return null;
  }

  Future<void> saveAo3Credentials({required String username, required String password}) async {
    final trimmedUser = username.trim();
    if (trimmedUser.isEmpty || password.isEmpty) {
      await clearAo3Credentials();
      return;
    }
    await _secureStore.write(_ao3Username, trimmedUser);
    await _secureStore.write(_ao3Password, password);
    hasAo3Credentials.value = true;
    ao3Username.value = trimmedUser;
  }

  Future<void> clearAo3Credentials() async {
    await _secureStore.delete(_ao3Username);
    await _secureStore.delete(_ao3Password);
    hasAo3Credentials.value = false;
  }

  Future<void> saveAo3Session(String value, [String? username]) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      await clearAo3Session();
      return;
    }
    await _secureStore.write(_ao3Session, Uri.decodeComponent(trimmed));
    hasAo3SessionToken.value = true;
    if (username != null && username.trim().isNotEmpty) {
      final trimmedUser = username.trim();
      await _secureStore.write(_ao3Username, trimmedUser);
      ao3Username.value = trimmedUser;
    }
  }

  Future<void> clearAo3Session() async {
    await _secureStore.delete(_ao3Session);
    await _secureStore.delete(_ao3Username);
    await _secureStore.delete(_ao3Password);
    hasAo3SessionToken.value = false;
    hasAo3Credentials.value = false;
    ao3Username.value = null;
  }

  Future<String?> readFfnSession() => _secureStore.read(_ffnSession);

  Future<({String email, String password})?> readFfnCredentials() async {
    final email = await _secureStore.read(_ffnEmail);
    final password = await _secureStore.read(_ffnPassword);
    if (email == null || email.isEmpty || password == null || password.isEmpty) return null;
    return (email: email, password: password);
  }

  Future<void> saveFfnCredentials({required String email, required String password}) async {
    await _secureStore.write(_ffnEmail, email.trim());
    await _secureStore.write(_ffnPassword, password);
    ffnAccount.value = email.trim();
  }

  Future<void> saveFfnSession(String token) async {
    await _secureStore.write(_ffnSession, token.trim());
    hasFfnSession.value = true;
  }

  Future<void> clearFfn() async {
    for (final key in [_ffnSession, _ffnEmail, _ffnPassword]) {
      await _secureStore.delete(key);
    }
    hasFfnSession.value = false;
    ffnAccount.value = null;
  }

  Future<void> clearIntegrationSecrets() async {
    await clearBookFusionApiKey();
    await clearAo3Session();
    await clearFfn();
  }

  Future<void> recordAbandonedFic(String ficId) async {
    final prefs = _settingsPrefs;
    if (prefs == null) return;
    final ids = {...?prefs.getStringList(_abandonedFicIdsKey), ficId};
    await prefs.setStringList(_abandonedFicIdsKey, ids.toList());
  }

  Future<bool> consumeAbandonedFic(String ficId) async {
    final prefs = _settingsPrefs;
    if (prefs == null) return false;
    final ids = prefs.getStringList(_abandonedFicIdsKey)?.toSet();
    if (ids == null || !ids.remove(ficId)) return false;
    await prefs.setStringList(_abandonedFicIdsKey, ids.toList());
    return true;
  }

  Future<bool> claimLateNightWhisper(DateTime localNow) async {
    final prefs = _settingsPrefs;
    if (prefs == null) return false;
    final dayKey = '${localNow.year}-${localNow.month}-${localNow.day}';
    if (prefs.getString(_lateNightWhisperKey) == dayKey) return false;
    await prefs.setString(_lateNightWhisperKey, dayKey);
    return true;
  }

  DateTime? get lastUpdateCheckAt {
    final ms = _settingsPrefs?.getInt(_lastUpdateCheckAtKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  Future<void> saveLastUpdateCheckAt(DateTime at) async {
    await _settingsPrefs?.setInt(_lastUpdateCheckAtKey, at.toUtc().millisecondsSinceEpoch);
  }

  ({String version, String url})? get cachedAvailableRelease {
    final prefs = _settingsPrefs;
    if (prefs == null) return null;
    final version = prefs.getString(_latestReleaseVersionKey);
    final url = prefs.getString(_latestReleaseUrlKey);
    if (version == null || url == null || version.isEmpty || url.isEmpty) return null;
    return (version: version, url: url);
  }

  Future<void> saveCachedAvailableRelease({required String version, required String url}) async {
    final prefs = _settingsPrefs;
    if (prefs == null) return;
    await prefs.setString(_latestReleaseVersionKey, version);
    await prefs.setString(_latestReleaseUrlKey, url);
  }

  String? get dismissedUpdateVersion => _settingsPrefs?.getString(_dismissedUpdateVersionKey);

  Future<void> saveDismissedUpdateVersion(String version) async {
    await _settingsPrefs?.setString(_dismissedUpdateVersionKey, version);
  }

  void _persist(ValueNotifier<bool> notifier, String key, bool fallback) {
    final prefs = _settingsPrefs;
    if (prefs == null) return;
    notifier.value = prefs.getBool(key) ?? fallback;
    void save() => prefs.setBool(key, notifier.value);
    notifier.addListener(save);
    _disposers.add(() => notifier.removeListener(save));
  }

  void _persistInt(ValueNotifier<int> notifier, String key) {
    final prefs = _settingsPrefs;
    if (prefs == null) return;
    notifier.value = prefs.getInt(key) ?? notifier.value;
    void save() => prefs.setInt(key, notifier.value);
    notifier.addListener(save);
    _disposers.add(() => notifier.removeListener(save));
  }

  void _unlockWhenBiometricsDisabled() {
    if (!biometricsEnabled.value) isUnlocked.value = true;
  }

  Future<void> _loadIntegrationSettings() async {
    final hasBookFusionApiKey =
        (await _secureStore.read(_bookFusionApiKey))?.trim().isNotEmpty == true;
    final hasAo3Session = (await _secureStore.read(_ao3Session))?.trim().isNotEmpty == true;
    final savedUsername = await _secureStore.read(_ao3Username);
    final savedPassword = await _secureStore.read(_ao3Password);
    final hasCredentials =
        savedUsername?.trim().isNotEmpty == true && savedPassword?.trim().isNotEmpty == true;

    this.hasBookFusionApiKey.value = hasBookFusionApiKey;
    hasAo3SessionToken.value = hasAo3Session;
    hasAo3Credentials.value = hasCredentials;
    ao3Username.value = savedUsername?.trim().isNotEmpty == true ? savedUsername!.trim() : null;

    hasFfnSession.value = (await _secureStore.read(_ffnSession))?.trim().isNotEmpty == true;
    final savedFfnEmail = (await _secureStore.read(_ffnEmail))?.trim();
    ffnAccount.value = savedFfnEmail?.isNotEmpty == true ? savedFfnEmail : null;
  }

  void dispose() {
    for (final dispose in _disposers) {
      dispose();
    }
    _disposers.clear();
  }
}

const _keychainMigratedKey = 'keychainFirstUnlockMigrated';
const _abandonedFicIdsKey = 'previouslyAbandonedFicIds';
const _lateNightWhisperKey = 'lastLateNightWhisperDate';
const _lastUpdateCheckAtKey = 'lastUpdateCheckAt';
const _latestReleaseVersionKey = 'latestReleaseVersion';
const _latestReleaseUrlKey = 'latestReleaseUrl';
const _dismissedUpdateVersionKey = 'dismissedUpdateVersion';
const _bookFusionApiKey = 'bookFusionApiKey';
const _ao3Session = 'ao3Session';
const _ao3Username = 'ao3Username';
const _ao3Password = 'ao3Password';
const _ffnSession = 'ffnSession';
const _ffnEmail = 'ffnEmail';
const _ffnPassword = 'ffnPassword';
