import 'package:ficshelf/utils/settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeLocalAuthentication extends LocalAuthentication {
  FakeLocalAuthentication(this.available);

  final bool available;

  @override
  Future<bool> get canCheckBiometrics async => available;

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async {
    return available ? [BiometricType.fingerprint] : [];
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Settings', () {
    test('loads persisted biometrics state and availability', () async {
      SharedPreferences.setMockInitialValues({'biometricsEnabled': true});

      final settings = Settings(localAuth: FakeLocalAuthentication(true));
      await settings.initialize();

      expect(settings.biometricsEnabled.value, true);
      expect(settings.biometricsAvailable.value, true);
      settings.dispose();
    });

    test('persists biometricsEnabled changes through the listener', () async {
      final settings = Settings(localAuth: FakeLocalAuthentication(false));
      await settings.initialize();

      settings.biometricsEnabled.value = true;
      await Future<void>.delayed(.zero);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('biometricsEnabled'), true);
      settings.dispose();
    });
  });
}
