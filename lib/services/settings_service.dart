import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:signals_hooks/signals_hooks.dart';

SharedPreferences? settingsPrefs;
LocalAuthentication? localAuth;

// Biometric setting signal
final biometricsEnabled = signal(false);

FlutterSignal<bool> useBiometricsEnabled() => useExistingSignal(biometricsEnabled);

final biometricsAvailable = signal(false);
FlutterSignal<bool> useBiometricAvailable() => useExistingSignal(biometricsAvailable);

// Initialize all persistent settings
Future<void> initializeSettingsPrefs() async {
  settingsPrefs = await SharedPreferences.getInstance();
  localAuth = LocalAuthentication();

  biometricsAvailable.value = !kIsWeb && await localAuth!.canCheckBiometrics;

  // Load and persist biometric setting
  biometricsEnabled.value = settingsPrefs?.getBool('biometricsEnabled') ?? false;
  effect(() => settingsPrefs?.setBool('biometricsEnabled', biometricsEnabled.value));
}
