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
  final kindleEmail = ValueNotifier(KindleEmailSettings.empty);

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

  Future<String?> readKindlePassword() => _secureStore.read(_kindleSmtpPassword);

  Future<void> saveKindleEmailSettings(KindleEmailSettings settings, {String? password}) async {
    await _settingsPrefs.setString(_kindleSenderEmail, settings.senderEmail.trim());
    await _settingsPrefs.setString(_kindleSmtpHost, settings.smtpHost.trim());
    await _settingsPrefs.setInt(_kindleSmtpPort, settings.smtpPort);
    await _settingsPrefs.setString(_kindleSmtpSecurity, settings.smtpSecurity.name);
    await _settingsPrefs.setString(_kindleRecipientEmail, settings.kindleEmail.trim());

    final trimmedPassword = password?.trim();
    if (trimmedPassword != null && trimmedPassword.isNotEmpty) {
      await _secureStore.write(_kindleSmtpPassword, trimmedPassword);
    }

    kindleEmail.value = settings.copyWith(
      senderEmail: settings.senderEmail.trim(),
      smtpHost: settings.smtpHost.trim(),
      kindleEmail: settings.kindleEmail.trim(),
      hasPassword: (trimmedPassword?.isNotEmpty == true) || settings.hasPassword,
    );
  }

  Future<void> clearKindleEmailSettings() async {
    await _settingsPrefs.remove(_kindleSenderEmail);
    await _settingsPrefs.remove(_kindleSmtpHost);
    await _settingsPrefs.remove(_kindleSmtpPort);
    await _settingsPrefs.remove(_kindleSmtpSecurity);
    await _settingsPrefs.remove(_kindleRecipientEmail);
    await _secureStore.delete(_kindleSmtpPassword);
    kindleEmail.value = KindleEmailSettings.empty;
  }

  void _enabledListener() {
    _settingsPrefs.setBool('biometricsEnabled', biometricsEnabled.value);
  }

  Future<void> _loadIntegrationSettings() async {
    final hasBookFusionApiKey =
        (await _secureStore.read(_bookFusionApiKey))?.trim().isNotEmpty == true;
    final hasAo3Session = (await _secureStore.read(_ao3Session))?.trim().isNotEmpty == true;
    final hasKindlePassword =
        (await _secureStore.read(_kindleSmtpPassword))?.trim().isNotEmpty == true;

    bookFusion.value = BookFusionSettings(hasApiKey: hasBookFusionApiKey);
    ao3.value = Ao3Settings(hasSession: hasAo3Session);
    kindleEmail.value = KindleEmailSettings(
      senderEmail: _settingsPrefs.getString(_kindleSenderEmail) ?? '',
      smtpHost: _settingsPrefs.getString(_kindleSmtpHost) ?? '',
      smtpPort: _settingsPrefs.getInt(_kindleSmtpPort) ?? 587,
      smtpSecurity: SmtpSecurity.fromName(_settingsPrefs.getString(_kindleSmtpSecurity)),
      kindleEmail: _settingsPrefs.getString(_kindleRecipientEmail) ?? '',
      hasPassword: hasKindlePassword,
    );
  }

  void dispose() {
    biometricsEnabled.removeListener(_enabledListener);
  }
}

const _bookFusionApiKey = 'bookFusionApiKey';
const _ao3Session = 'ao3Session';
const _kindleSmtpPassword = 'kindleSmtpPassword';
const _kindleSenderEmail = 'kindleSenderEmail';
const _kindleSmtpHost = 'kindleSmtpHost';
const _kindleSmtpPort = 'kindleSmtpPort';
const _kindleSmtpSecurity = 'kindleSmtpSecurity';
const _kindleRecipientEmail = 'kindleRecipientEmail';
