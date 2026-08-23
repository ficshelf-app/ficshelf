import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/network/dto/app_user.dart';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

import '../support/test_harness.dart';

class RecordingSyncService extends Mock implements SyncService {
  final List<String> syncCalls = [];
  Object? error;
  bool applyingRemoteChanges = false;

  @override
  bool get isApplyingRemoteChanges => applyingRemoteChanges;

  @override
  Future<int> sync(String userId) async {
    if (error != null) throw error!;
    syncCalls.add(userId);
    return 0;
  }
}

class FakeUserService extends Mock implements UserService {
  @override
  final ValueNotifier<AppUser?> currentUser = ValueNotifier<AppUser?>(null);
}

class RecordingErrorReporter extends ErrorReporter {
  int logCalls = 0;

  @override
  void log(dynamic error, StackTrace? stackTrace) {
    logCalls++;
  }
}

void main() {
  late Database db;
  late RecordingSyncService syncService;
  late FakeUserService userService;
  late RecordingErrorReporter errorReporter;
  late AutoSyncService service;

  setUp(() {
    db = createInMemoryDatabase();
    syncService = RecordingSyncService();
    userService = FakeUserService();
    errorReporter = RecordingErrorReporter();
    service = AutoSyncService(db.ficsDao, db.shelvesDao, userService, syncService, errorReporter);
  });

  tearDown(() async {
    service.dispose();
    userService.currentUser.dispose();
    await db.close();
  });

  group('AutoSyncService lifecycle', () {
    test('start is idempotent and performs immediate sync for online users', () async {
      userService.currentUser.value = createTestAppUser(type: .online, id: 'user-1');

      await service.start();
      await service.start();

      expect(service.isRunning.value, true);
      expect(syncService.syncCalls, ['user-1']);
    });

    test('does not sync for offline or null users', () async {
      await service.start();
      userService.currentUser.value = createTestAppUser(type: .offline);
      service.stop();
      await service.start();

      expect(syncService.syncCalls, isEmpty);
    });

    test('user online status changes start and stop the service', () async {
      userService.currentUser.value = createTestAppUser(type: .online, id: 'user-2');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(service.isRunning.value, true);
      expect(syncService.syncCalls, contains('user-2'));

      userService.currentUser.value = null;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(service.isRunning.value, false);
    });
  });

  group('AutoSyncService triggers', () {
    test('fic, shelf, and assignment table updates trigger sync', () async {
      userService.currentUser.value = createTestAppUser(type: .online, id: 'user-3');
      await service.start();
      syncService.syncCalls.clear();

      await db.ficsDao.createFic(createTestFicsCompanion(title: 'Updated Fic'));
      await Future<void>.delayed(const Duration(milliseconds: 450));
      expect(syncService.syncCalls, ['user-3']);

      syncService.syncCalls.clear();
      final shelf = await db.shelvesDao.createShelf(
        createTestShelfCompanion(name: 'Updated Shelf'),
      );
      await Future<void>.delayed(const Duration(milliseconds: 450));
      expect(syncService.syncCalls, ['user-3']);

      syncService.syncCalls.clear();
      final fic = await db.ficsDao.createFic(createTestFicsCompanion(title: 'Assigned Fic'));
      await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);
      await Future<void>.delayed(const Duration(milliseconds: 450));
      expect(syncService.syncCalls, ['user-3']);
    });

    test('ignores local update notifications while remote changes are being applied', () async {
      userService.currentUser.value = createTestAppUser(type: .online, id: 'user-5');
      await service.start();
      syncService.syncCalls.clear();
      syncService.applyingRemoteChanges = true;

      await db.ficsDao.createFic(createTestFicsCompanion(title: 'Remote Winner'));
      await Future<void>.delayed(const Duration(milliseconds: 450));

      expect(syncService.syncCalls, isEmpty);
    });

    test('logs sync errors without throwing', () async {
      syncService.error = Exception('sync failed');
      userService.currentUser.value = createTestAppUser(type: .online, id: 'user-4');
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(errorReporter.logCalls, greaterThanOrEqualTo(1));
      expect(service.isRunning.value, true);
    });
  });
}
