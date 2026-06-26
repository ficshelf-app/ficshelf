import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ficshelf/models/integration_settings.dart';

abstract class SecureSettingsStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureSettingsStore implements SecureSettingsStore {
  final FlutterSecureStorage _storage;

  const FlutterSecureSettingsStore([this._storage = const FlutterSecureStorage()]);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);
}

class SharedPreferencesSecureSettingsStore implements SecureSettingsStore {
  const SharedPreferencesSecureSettingsStore();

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

@singleton
class Settings {
  final biometricsEnabled = ValueNotifier(false);
  final biometricsAvailable = ValueNotifier(false);
  final bookFusion = ValueNotifier(BookFusionSettings.empty);
  final ao3 = ValueNotifier(Ao3Settings.empty);

  final LocalAuthentication localAuth;
  final SecureSettingsStore _secureStore;
  late SharedPreferences _settingsPrefs;

  Settings({LocalAuthentication? localAuth, SecureSettingsStore? secureStore})
    : localAuth = localAuth ?? LocalAuthentication(),
      _secureStore =
          secureStore ??
          (kIsWeb
              ? const SharedPreferencesSecureSettingsStore()
              : const FlutterSecureSettingsStore());

  @factoryMethod
  static Future<Settings> create() async {
    final service = Settings();
    await service.initialize();
    return service;
  }

  Future<void> initialize() async {
    _settingsPrefs = await SharedPreferences.getInstance();

    biometricsEnabled.value = _settingsPrefs.getBool('biometricsEnabled') ?? false;
    biometricsAvailable.value =
        !kIsWeb &&
        await localAuth.canCheckBiometrics &&
        (await localAuth.getAvailableBiometrics()).isNotEmpty;
    await _loadIntegrationSettings();

    biometricsEnabled.addListener(_enabledListener);
  }

  Future<String?> readBookFusionApiKey() => _secureStore.read(_bookFusionApiKey);

  Future<void> saveBookFusionApiKey(String apiKey) async {
    final trimmedApiKey = apiKey.trim();
    if (trimmedApiKey.isEmpty) {
      await clearBookFusionApiKey();
      return;
    }

    await _secureStore.write(_bookFusionApiKey, trimmedApiKey);
    bookFusion.value = const BookFusionSettings(hasApiKey: true);
  }

  Future<void> clearBookFusionApiKey() async {
    await _secureStore.delete(_bookFusionApiKey);
    bookFusion.value = BookFusionSettings.empty;
  }

  Future<String?> readAo3Session() => _secureStore.read(_ao3Session);

  Future<void> saveAo3Session(String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      await clearAo3Session();
      return;
    }
    await _secureStore.write(_ao3Session, trimmed);
    ao3.value = const Ao3Settings(hasSession: true);
  }

  Future<void> clearAo3Session() async {
    await _secureStore.delete(_ao3Session);
    ao3.value = Ao3Settings.empty;
  }

  void _enabledListener() {
    _settingsPrefs.setBool('biometricsEnabled', biometricsEnabled.value);
  }

  Future<void> _loadIntegrationSettings() async {
    final hasBookFusionApiKey =
        (await _secureStore.read(_bookFusionApiKey))?.trim().isNotEmpty == true;
    final hasAo3Session = (await _secureStore.read(_ao3Session))?.trim().isNotEmpty == true;

    bookFusion.value = BookFusionSettings(hasApiKey: hasBookFusionApiKey);
    ao3.value = Ao3Settings(hasSession: hasAo3Session);
  }

  void dispose() {
    biometricsEnabled.removeListener(_enabledListener);
  }
}

const _bookFusionApiKey = 'bookFusionApiKey';
const _ao3Session = 'ao3Session';
