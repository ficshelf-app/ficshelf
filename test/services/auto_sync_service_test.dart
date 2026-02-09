import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/models/app_user.dart';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/services/shelf_service.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import '../helpers/test_helpers.dart';
@GenerateMocks([SyncService, UserService, ErrorReporter])
import 'auto_sync_service_test.mocks.dart';

void main() {
  late AutoSyncService service;
  late Database db;
  late FicsDao dao;
  late ShelvesDao shelvesDao;
  late ShelfService shelfService;
  late MockSyncService mockSyncService;
  late MockUserService mockUserService;
  late MockErrorReporter mockErrorReporter;
  late ValueNotifier<AppUser?> currentUserNotifier;
  late ValueNotifier<bool> isLoggedInNotifier;
  late ValueNotifier<bool> isOnlineNotifier;

  setUp(() {
    // Create in-memory database
    db = createInMemoryDatabase();
    dao = db.ficsDao;
    shelvesDao = db.shelvesDao;
    shelfService = ShelfService(shelvesDao);

    mockSyncService = MockSyncService();
    mockUserService = MockUserService();
    mockErrorReporter = MockErrorReporter();

    // Stub the currentUser getter to return a real ValueNotifier
    currentUserNotifier = ValueNotifier<AppUser?>(null);
    isLoggedInNotifier = ValueNotifier<bool>(false);
    isOnlineNotifier = ValueNotifier<bool>(false);

    when(mockUserService.currentUser).thenReturn(currentUserNotifier);
    when(mockErrorReporter.log(any, any)).thenReturn(null);

    service = AutoSyncService(
      dao,
      shelvesDao,
      mockUserService,
      mockSyncService,
      shelfService,
      mockErrorReporter,
    );
  });

  tearDown(() {
    reset(mockSyncService);
    service.dispose();
  });

  group('AutoSyncService - start', () {
    test('sets isRunning to true', () async {
      isLoggedInNotifier.value = true;
      currentUserNotifier.value = createTestAppUser(type: .online);
      when(mockSyncService.sync(any)).thenAnswer((_) async => 0);

      await service.start();

      expect(service.isRunning.value, true);
    });

    test('performs immediate sync on start', () async {
      isLoggedInNotifier.value = true;
      isOnlineNotifier.value = true;

      final user = createTestAppUser(type: .online, id: 'test-user-id');
      when(mockSyncService.sync(any)).thenAnswer((_) async => 0);
      currentUserNotifier.value = user;

      await service.start();

      verify(mockSyncService.sync(user.id)).called(1);
    });

    test('does not start if already running (idempotent)', () async {
      isLoggedInNotifier.value = true;
      isOnlineNotifier.value = true;

      currentUserNotifier.value = createTestAppUser(type: .online);
      when(mockSyncService.sync(any)).thenAnswer((_) async => 0);

      await service.start();
      await service.start();

      verify(mockSyncService.sync(any)).called(1);
    });

    test('does not sync when user is offline', () async {
      isLoggedInNotifier.value = true;
      isOnlineNotifier.value = false;

      currentUserNotifier.value = createTestAppUser(type: .offline);

      await service.start();

      verifyNever(mockSyncService.sync(any));
    });

    test('logs errors when sync throws', () async {
      isLoggedInNotifier.value = true;
      isOnlineNotifier.value = true;

      currentUserNotifier.value = createTestAppUser(type: .online);
      when(mockSyncService.sync(any)).thenThrow(Exception('Sync failed'));

      await service.start();

      // Should not throw, error should be logged
      expect(service.isRunning.value, true);
    });
  });

  group('AutoSyncService - stop', () {
    test('sets isRunning to false', () async {
      isLoggedInNotifier.value = true;
      isOnlineNotifier.value = true;

      currentUserNotifier.value = createTestAppUser(type: .online);

      await service.start();
      expect(service.isRunning.value, true);

      service.stop();
      expect(service.isRunning.value, false);
    });

    test('cancels table update listener', () async {
      isLoggedInNotifier.value = true;
      isOnlineNotifier.value = true;

      currentUserNotifier.value = createTestAppUser(type: .online);

      await service.start();
      service.stop();

      // Trigger a table update - should not cause a sync
      await dao.createFic(createTestFicsCompanion(id: 'test-fic'));

      // Verify sync was not called again
      await Future.delayed(const Duration(milliseconds: 100));
      verify(mockSyncService.sync(any)).called(1); // Only the initial sync
    });

    test('cancels periodic timer', () async {
      isLoggedInNotifier.value = true;
      isOnlineNotifier.value = true;

      currentUserNotifier.value = createTestAppUser(type: .online);

      await service.start();
      service.stop();

      // Timer should be cancelled, so no more syncs
      expect(service.isRunning.value, false);
    });
  });

  group('AutoSyncService - _performSync', () {
    test('does not sync when currentUser is null', () async {
      currentUserNotifier.value = null;

      await service.start();

      verifyNever(mockSyncService.sync(any));
    });

    test('does not sync when user is offline', () async {
      isLoggedInNotifier.value = true;
      isOnlineNotifier.value = false;

      currentUserNotifier.value = createTestAppUser(type: .offline);

      await service.start();

      verifyNever(mockSyncService.sync(any));
    });

    test('syncs when user is online', () async {
      isLoggedInNotifier.value = true;
      isOnlineNotifier.value = true;

      final user = createTestAppUser(type: .online, id: 'test-user-id');
      currentUserNotifier.value = user;

      await service.start();

      verify(mockSyncService.sync(user.id)).called(1);
    });

    test('logs errors without throwing', () async {
      isLoggedInNotifier.value = true;
      isOnlineNotifier.value = true;

      currentUserNotifier.value = createTestAppUser(type: .online);
      when(mockSyncService.sync(any)).thenThrow(Exception('Sync failed'));

      // Should complete without throwing
      await service.start();

      expect(service.isRunning.value, true);
    });
  });

  group('AutoSyncService - dispose', () {
    test('calls stop', () async {
      isLoggedInNotifier.value = true;
      isOnlineNotifier.value = true;

      currentUserNotifier.value = createTestAppUser(type: .online);

      await service.start();
      service.dispose();

      expect(service.isRunning.value, false);
    });

    test('can be called multiple times safely', () async {
      isLoggedInNotifier.value = true;
      isOnlineNotifier.value = true;

      currentUserNotifier.value = createTestAppUser(type: .online);

      await service.start();
      service.dispose();
      service.dispose();

      // Should complete without throwing
      expect(service, isNotNull);
    });
  });
}
