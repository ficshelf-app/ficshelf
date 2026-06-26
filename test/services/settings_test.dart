import 'package:ficshelf/models/integration_settings.dart';
import 'package:ficshelf/utils/settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/test_harness.dart';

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

      final settings = Settings(
        localAuth: FakeLocalAuthentication(true),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();

      expect(settings.biometricsEnabled.value, true);
      expect(settings.biometricsAvailable.value, true);
      settings.dispose();
    });

    test('persists biometricsEnabled changes through the listener', () async {
      final settings = Settings(
        localAuth: FakeLocalAuthentication(false),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();

      settings.biometricsEnabled.value = true;
      await Future<void>.delayed(.zero);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('biometricsEnabled'), true);
      settings.dispose();
    });

    test('shared preferences secure store persists values with secure prefix', () async {
      const secureStore = SharedPreferencesSecureSettingsStore();

      await secureStore.write('token', 'secret');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('secure.token'), 'secret');
      expect(await secureStore.read('token'), 'secret');

      await secureStore.delete('token');

      expect(await secureStore.read('token'), null);
    });

    test('saves and clears BookFusion API key in secure storage', () async {
      final secureStore = TestSecureSettingsStore();
      final settings = Settings(
        localAuth: FakeLocalAuthentication(false),
        secureStore: secureStore,
      );
      await settings.initialize();

      await settings.saveBookFusionApiKey(' api-key ');

      expect(settings.bookFusion.value.hasApiKey, true);
      expect(await settings.readBookFusionApiKey(), 'api-key');

      await settings.clearBookFusionApiKey();

      expect(settings.bookFusion.value.hasApiKey, false);
      expect(await settings.readBookFusionApiKey(), null);
      settings.dispose();
    });

    test('saves and clears Kindle settings across preferences and secure storage', () async {
      final secureStore = TestSecureSettingsStore();
      final settings = Settings(
        localAuth: FakeLocalAuthentication(false),
        secureStore: secureStore,
      );
      await settings.initialize();

      await settings.saveKindleEmailSettings(
        const KindleEmailSettings(
          senderEmail: ' sender@example.com ',
          smtpHost: ' smtp.example.com ',
          smtpPort: 465,
          smtpSecurity: .ssl,
          kindleEmail: ' kindle@example.com ',
          hasPassword: false,
        ),
        password: ' secret ',
      );

      expect(settings.kindleEmail.value.senderEmail, 'sender@example.com');
      expect(settings.kindleEmail.value.smtpHost, 'smtp.example.com');
      expect(settings.kindleEmail.value.smtpPort, 465);
      expect(settings.kindleEmail.value.smtpSecurity, SmtpSecurity.ssl);
      expect(settings.kindleEmail.value.kindleEmail, 'kindle@example.com');
      expect(settings.kindleEmail.value.hasPassword, true);
      expect(await settings.readKindlePassword(), 'secret');

      await settings.clearKindleEmailSettings();

      expect(settings.kindleEmail.value.isConfigured, false);
      expect(await settings.readKindlePassword(), null);
      settings.dispose();
    });

    test('saves, reads, and clears the AO3 session token', () async {
      final secureStore = TestSecureSettingsStore();
      final settings = Settings(
        localAuth: FakeLocalAuthentication(false),
        secureStore: secureStore,
      );
      await settings.initialize();

      expect(await settings.readAo3Session(), isNull);
      expect(settings.ao3.value.hasSession, false);

      await settings.saveAo3Session('  my-session-value  ');
      expect(await settings.readAo3Session(), 'my-session-value');
      expect(settings.ao3.value.hasSession, true);

      await settings.saveAo3Session('   ');
      expect(await settings.readAo3Session(), isNull);
      expect(settings.ao3.value.hasSession, false);

      await settings.saveAo3Session('again');
      await settings.clearAo3Session();
      expect(await settings.readAo3Session(), isNull);
      expect(settings.ao3.value.hasSession, false);
      settings.dispose();
    });
  });
}
