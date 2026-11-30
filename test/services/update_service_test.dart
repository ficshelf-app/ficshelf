import 'dart:convert';

import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/services/update_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/test_harness.dart';

void main() {
  late Settings settings;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    settings = Settings(
      localAuth: TestLocalAuthentication(false),
      secureStore: TestSecureSettingsStore(),
    );
    await settings.initialize();
  });

  tearDown(() {
    settings.dispose();
  });

  group('UpdateService', () {
    test('compares semantic versions accurately', () {
      expect(UpdateService.isNewerVersion('v1.0.1', '1.0.0'), isTrue);
      expect(UpdateService.isNewerVersion('1.1.0', '1.0.9'), isTrue);
      expect(UpdateService.isNewerVersion('2.0', '1.9.9'), isTrue);
      expect(UpdateService.isNewerVersion('v1.0.0', '1.0.0'), isFalse);
      expect(UpdateService.isNewerVersion('1.0.0', '1.0.1'), isFalse);
      expect(UpdateService.isNewerVersion('invalid', '1.0.0'), isFalse);
    });

    test('fetches latest GitHub release on Android and throttles for 24h', () async {
      var requests = 0;
      var currentTime = DateTime.utc(2026, 11, 29, 12);
      final client = MockClient((request) async {
        requests++;
        return http.Response(
          jsonEncode({
            'tag_name': 'v1.1.0',
            'html_url': 'https://github.com/ficshelf-app/ficshelf/releases/tag/v1.1.0',
          }),
          200,
        );
      });

      final service = UpdateService(
        settings,
        client,
        currentVersion: '1.0.5',
        now: () => currentTime,
        isAndroidOverride: true,
      );

      await service.checkIfDue();
      expect(requests, 1);
      expect(service.availableUpdate.value, (
        version: '1.1.0',
        url: 'https://github.com/ficshelf-app/ficshelf/releases/tag/v1.1.0',
      ));

      // Within 24h: throttled, no network call.
      currentTime = currentTime.add(const Duration(hours: 23));
      await service.checkIfDue();
      expect(requests, 1);

      // Re-instantiating within 24h restores the cached update immediately.
      final restarted = UpdateService(
        settings,
        client,
        currentVersion: '1.0.5',
        now: () => currentTime,
        isAndroidOverride: true,
      );
      expect(restarted.availableUpdate.value?.version, '1.1.0');

      // After 24h: checks again.
      currentTime = currentTime.add(const Duration(hours: 2));
      await restarted.checkIfDue();
      expect(requests, 2);
    });

    test('suppresses dismissed release version until a newer one is published', () async {
      var latestTag = 'v1.1.0';
      var currentTime = DateTime.utc(2026, 11, 29, 12);
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'tag_name': latestTag,
            'html_url': 'https://github.com/ficshelf-app/ficshelf/releases/tag/$latestTag',
          }),
          200,
        ),
      );

      final service = UpdateService(
        settings,
        client,
        currentVersion: '1.0.5',
        now: () => currentTime,
        isAndroidOverride: true,
      );

      await service.checkIfDue();
      expect(service.availableUpdate.value?.version, '1.1.0');

      await service.dismiss();
      expect(service.availableUpdate.value, isNull);
      expect(settings.dismissedUpdateVersion, '1.1.0');

      latestTag = 'v1.2.0';
      currentTime = currentTime.add(const Duration(hours: 25));
      await service.checkIfDue();
      expect(service.availableUpdate.value?.version, '1.2.0');
    });

    test('skips check on non-Android platforms and fails silently on HTTP errors', () async {
      var requests = 0;
      final client = MockClient((_) async {
        requests++;
        return http.Response('rate limited', 403);
      });

      final nonAndroid = UpdateService(
        settings,
        client,
        currentVersion: '1.0.5',
        isAndroidOverride: false,
      );
      await nonAndroid.checkIfDue();
      expect(requests, 0);

      final android = UpdateService(
        settings,
        client,
        currentVersion: '1.0.5',
        isAndroidOverride: true,
      );
      await android.checkIfDue();
      expect(requests, 1);
      expect(android.availableUpdate.value, isNull);
    });
  });
}
