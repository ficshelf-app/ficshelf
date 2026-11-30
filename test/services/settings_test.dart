import 'package:ficshelf/core/utils/settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/test_harness.dart';

class _CountingLocalAuthentication extends TestLocalAuthentication {
  new(super.available);

  int isDeviceSupportedCalls = 0;

  @override
  Future<bool> isDeviceSupported() {
    isDeviceSupportedCalls++;
    return super.isDeviceSupported();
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
        localAuth: TestLocalAuthentication(true),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();

      expect(settings.biometricsEnabled.value, true);
      expect(settings.biometricsAvailable.value, true);
      settings.dispose();
    });

    test('turns the lock off at startup when the device cannot authenticate', () async {
      SharedPreferences.setMockInitialValues({'biometricsEnabled': true});

      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();

      expect(settings.biometricsAvailable.value, false);
      expect(settings.biometricsEnabled.value, false);
      expect(settings.isUnlocked.value, true);
      expect(settings.biometricsDisabledAtStartup, true);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('biometricsEnabled'), false);
      settings.dispose();
    });

    test('keeps biometrics enabled when startup skips the device check', () async {
      SharedPreferences.setMockInitialValues({'biometricsEnabled': true});
      final localAuth = _CountingLocalAuthentication(false);
      final settings = Settings(localAuth: localAuth, secureStore: TestSecureSettingsStore());

      await settings.initialize(checkBiometrics: false);

      expect(localAuth.isDeviceSupportedCalls, 0);
      expect(settings.biometricsAvailable.value, false);
      expect(settings.biometricsEnabled.value, true);
      expect(settings.biometricsDisabledAtStartup, false);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('biometricsEnabled'), true);
      settings.dispose();
    });

    test('stays unlocked when biometrics are supported but the lock is off', () async {
      final settings = Settings(
        localAuth: TestLocalAuthentication(true),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();

      expect(settings.isUnlocked.value, true);
      settings.dispose();
    });

    test('unlocks when the lock is turned off while locked', () async {
      SharedPreferences.setMockInitialValues({'biometricsEnabled': true});
      final settings = Settings(
        localAuth: TestLocalAuthentication(true),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();
      expect(settings.isUnlocked.value, false);

      settings.biometricsEnabled.value = false;

      expect(settings.isUnlocked.value, true);
      settings.dispose();
    });

    test('persists biometricsEnabled changes through the listener', () async {
      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();

      settings.biometricsEnabled.value = true;
      await Future<void>.delayed(.zero);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('biometricsEnabled'), true);
      settings.dispose();
    });

    test('FicHub is on by default and the toggle persists', () async {
      Future<Settings> open() async {
        final settings = Settings(
          localAuth: TestLocalAuthentication(false),
          secureStore: TestSecureSettingsStore(),
        );
        await settings.initialize();
        return settings;
      }

      final first = await open();
      expect(first.fichubEnabled.value, true);

      first.fichubEnabled.value = false;
      await Future<void>.delayed(.zero);
      first.dispose();

      final second = await open();
      expect(second.fichubEnabled.value, false);
      second.dispose();
    });

    test('racing sources is on by default and the toggle persists', () async {
      Future<Settings> open() async {
        final settings = Settings(
          localAuth: TestLocalAuthentication(false),
          secureStore: TestSecureSettingsStore(),
        );
        await settings.initialize();
        return settings;
      }

      final first = await open();
      expect(first.raceSources.value, true);

      first.raceSources.value = false;
      await Future<void>.delayed(.zero);
      first.dispose();

      final second = await open();
      expect(second.raceSources.value, false);
      second.dispose();
    });

    test('checking ongoing fics is off by default and the toggle persists', () async {
      Future<Settings> open() async {
        final settings = Settings(
          localAuth: TestLocalAuthentication(false),
          secureStore: TestSecureSettingsStore(),
        );
        await settings.initialize();
        return settings;
      }

      final first = await open();
      expect(first.checkOngoingFics.value, false);

      first.checkOngoingFics.value = true;
      await Future<void>.delayed(.zero);
      first.dispose();

      final second = await open();
      expect(second.checkOngoingFics.value, true);
      second.dispose();
    });

    test('personal project notice defaults to visible and dismissal persists', () async {
      Future<Settings> open() async {
        final settings = Settings(
          localAuth: TestLocalAuthentication(false),
          secureStore: TestSecureSettingsStore(),
        );
        await settings.initialize();
        return settings;
      }

      final first = await open();
      expect(first.personalProjectNoticeDismissed.value, false);

      first.personalProjectNoticeDismissed.value = true;
      await Future<void>.delayed(.zero);
      first.dispose();

      final second = await open();
      expect(second.personalProjectNoticeDismissed.value, true);
      second.dispose();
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
        localAuth: TestLocalAuthentication(false),
        secureStore: secureStore,
      );
      await settings.initialize();

      await settings.saveBookFusionApiKey(' api-key ');

      expect(settings.hasBookFusionApiKey.value, true);
      expect(await settings.readBookFusionApiKey(), 'api-key');

      await settings.clearBookFusionApiKey();

      expect(settings.hasBookFusionApiKey.value, false);
      expect(await settings.readBookFusionApiKey(), null);
      settings.dispose();
    });

    test('saves, reads, and clears the AO3 session token', () async {
      final secureStore = TestSecureSettingsStore();
      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: secureStore,
      );
      await settings.initialize();

      expect(await settings.readAo3Session(), isNull);
      expect(settings.hasAo3SessionToken.value, false);

      await settings.saveAo3Session('  my-session-value  ');
      expect(await settings.readAo3Session(), 'my-session-value');
      expect(settings.hasAo3SessionToken.value, true);

      await settings.saveAo3Session('   ');
      expect(await settings.readAo3Session(), isNull);
      expect(settings.hasAo3SessionToken.value, false);

      await settings.saveAo3Session('again');
      await settings.clearAo3Session();
      expect(await settings.readAo3Session(), isNull);
      expect(settings.hasAo3SessionToken.value, false);
      settings.dispose();
    });

    test('saves, reads, and clears AO3 credentials', () async {
      final secureStore = TestSecureSettingsStore();
      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: secureStore,
      );
      await settings.initialize();

      expect(await settings.readAo3Credentials(), isNull);
      expect(settings.hasAo3Credentials.value, false);
      expect(settings.ao3Username.value, isNull);

      await settings.saveAo3Credentials(username: ' myuser ', password: ' secret ');
      expect(settings.hasAo3Credentials.value, true);
      expect(settings.ao3Username.value, 'myuser');
      final creds = await settings.readAo3Credentials();
      expect(creds?.username, 'myuser');
      expect(creds?.password, ' secret ');

      await settings.clearAo3Credentials();
      expect(settings.hasAo3Credentials.value, false);
      expect(await settings.readAo3Credentials(), isNull);
      settings.dispose();
    });

    test('saves, reads, and clears the FFN login', () async {
      final secureStore = TestSecureSettingsStore();
      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: secureStore,
      );
      await settings.initialize();

      expect(await settings.readFfnSession(), isNull);
      expect(await settings.readFfnCredentials(), isNull);
      expect(settings.hasFfnSession.value, false);
      expect(settings.ffnAccount.value, isNull);

      await settings.saveFfnCredentials(email: ' me@example.com ', password: ' secret ');
      expect(settings.ffnAccount.value, 'me@example.com');

      await settings.saveFfnSession(' token-1 ');
      expect(await settings.readFfnSession(), 'token-1');
      expect(await settings.readFfnCredentials(), (email: 'me@example.com', password: ' secret '));
      expect(settings.hasFfnSession.value, true);

      await settings.saveFfnSession('token-2');
      expect(await settings.readFfnSession(), 'token-2');
      expect(settings.ffnAccount.value, 'me@example.com');

      await settings.clearFfn();
      expect(await settings.readFfnSession(), isNull);
      expect(await settings.readFfnCredentials(), isNull);
      expect(settings.hasFfnSession.value, false);
      expect(settings.ffnAccount.value, isNull);
      settings.dispose();
    });

    test('restores the FFN login state on startup', () async {
      final secureStore = TestSecureSettingsStore();
      await secureStore.write('ffnSession', 'token');
      await secureStore.write('ffnEmail', 'me@example.com');
      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: secureStore,
      );
      await settings.initialize();

      expect(settings.hasFfnSession.value, true);
      expect(settings.ffnAccount.value, 'me@example.com');
      settings.dispose();
    });
  });
}
