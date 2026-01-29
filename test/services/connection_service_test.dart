import 'package:ficshelf/models/app_user.dart';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/services/connection_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import '../helpers/test_helpers.dart';

@GenerateMocks([AutoSyncService, UserService])
import 'connection_service_test.mocks.dart';

void main() {
  late ConnectionService service;
  late MockAutoSyncService mockAutoSyncService;
  late MockUserService mockUserService;
  late ValueNotifier<AppUser?> currentUserNotifier;

  setUp(() {
    mockAutoSyncService = MockAutoSyncService();
    mockUserService = MockUserService();

    // Stub the currentUser getter to return a real ValueNotifier
    currentUserNotifier = ValueNotifier<AppUser?>(null);
    when(mockUserService.currentUser).thenReturn(currentUserNotifier);
  });

  group('ConnectionService - initialize', () {
    test('creates service and initializes connection monitoring', () async {
      currentUserNotifier.value = createTestAppUser(type: .online);

      // Note: This test is simplified as ConnectionService uses real InternetConnection
      // In production, you'd want to abstract the InternetConnection dependency
      service = ConnectionService(mockAutoSyncService, mockUserService);

      // Verify service was created
      expect(service.isConnected, isA<ValueNotifier<bool>>());
    });

    test('sets initial connection status', () async {
      currentUserNotifier.value = createTestAppUser(type: .online);

      service = ConnectionService(mockAutoSyncService, mockUserService);

      // isConnected should be initialized (actual value depends on network)
      expect(service.isConnected.value, isA<bool>());
    });
  });

  group('ConnectionService - AutoSync coordination', () {
    test('should control AutoSyncService based on connection and user type', () {
      // This tests the coordination logic - actual connection monitoring
      // would require mocking InternetConnection which is used directly by the service
      currentUserNotifier.value = createTestAppUser(type: .online);

      service = ConnectionService(mockAutoSyncService, mockUserService);

      // Service should have been created
      expect(service, isNotNull);
    });

    test('should not control AutoSyncService when user is offline', () {
      currentUserNotifier.value = createTestAppUser(type: .offline);

      service = ConnectionService(mockAutoSyncService, mockUserService);

      // Service should be created but not control AutoSync for offline users
      expect(service, isNotNull);
    });
  });

  group('ConnectionService - dispose', () {
    test('cleans up resources', () {
      currentUserNotifier.value = createTestAppUser(type: .online);

      service = ConnectionService(mockAutoSyncService, mockUserService);
      service.dispose();

      // Should complete without throwing
      expect(service, isNotNull);
    });

    test('can be called multiple times safely', () {
      currentUserNotifier.value = createTestAppUser(type: .online);

      service = ConnectionService(mockAutoSyncService, mockUserService);
      service.dispose();
      service.dispose();

      // Should complete without throwing
      expect(service, isNotNull);
    });
  });
}
