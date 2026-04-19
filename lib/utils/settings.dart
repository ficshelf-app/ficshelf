import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

@singleton
class Settings {
  final biometricsEnabled = ValueNotifier(false);
  final biometricsAvailable = ValueNotifier(false);

  final LocalAuthentication localAuth;
  late SharedPreferences _settingsPrefs;

  Settings({LocalAuthentication? localAuth}) : localAuth = localAuth ?? LocalAuthentication();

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

    biometricsEnabled.addListener(_enabledListener);
  }

  void _enabledListener() {
    _settingsPrefs.setBool('biometricsEnabled', biometricsEnabled.value);
  }

  void dispose() {
    biometricsEnabled.removeListener(_enabledListener);
  }
}
