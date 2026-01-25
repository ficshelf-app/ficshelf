import 'package:flutter_debouncer/flutter_debouncer.dart';
import 'package:signals_hooks/signals_hooks.dart';
import 'package:shared_preferences/shared_preferences.dart';

SharedPreferences? settingsPrefs;

final refreshTrigger = signal(0);
FlutterSignal<int> useRefreshTrigger() => useExistingSignal(refreshTrigger);
final _debouncer = Debouncer();
void triggerRefresh() => _debouncer.debounce(
  duration: const Duration(milliseconds: 500),
  onDebounce: () => refreshTrigger.value++,
  type: .leadingEdge,
);

final biometricsEnabled = signal(false);
FlutterSignal<bool> useBiometricsEnabled() => useExistingSignal(biometricsEnabled);

Future<void> initializeSettingsPrefs() async {
  settingsPrefs = await SharedPreferences.getInstance();

  biometricsEnabled.value = settingsPrefs?.getBool('biometricsEnabled') ?? false;
  effect(() => settingsPrefs?.setBool('biometricsEnabled', biometricsEnabled.value));
}
