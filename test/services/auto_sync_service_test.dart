import 'dart:async';

import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_harness.dart';

class RecordingSyncService extends Fake implements SyncService {
  final List<String> syncCalls = [];
  Exception? error;
  bool applyingRemoteChanges = false;

  @override
  bool get isApplyingRemoteChanges => applyingRemoteChanges;

  Completer<void>? gate;

  @override
  Future<int> sync(String userId) async {
    if (error != null) throw error!;
    syncCalls.add(userId);
    await gate?.future;
    return 0;
  }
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
    service = AutoSyncService(db.ficsDao, userService, syncService, errorReporter);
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

    testWidgets('stop cancels the periodic sync of a start that overlapped a sync', (tester) async {
      userService.currentUser.value = createTestAppUser(type: .online, id: 'user-2');
      syncService.gate = Completer<void>();

      unawaited(service.start());
      service.stop();
      unawaited(service.start());
      syncService.gate!.complete();
      await tester.pump();
      service.stop();
      syncService.syncCalls.clear();

      await tester.pump(const Duration(minutes: 10));

      expect(syncService.syncCalls, isEmpty);
    });

    test('does not sync for offline or null users', () async {
      await service.start();
      userService.currentUser.value = createTestAppUser(type: .offline);
      service.stop();
      await service.start();

      expect(syncService.syncCalls, isEmpty);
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

    test('refresh state writes do not trigger sync', () async {
      userService.currentUser.value = createTestAppUser(type: .online, id: 'user-6');
      await service.start();
      syncService.syncCalls.clear();

      final now = DateTime.now().toUtc();
      await db.refreshDao.recordCheck(
        'fic-1',
        checkedAt: now,
        nextCheckAt: now,
        consecutiveFailures: 0,
      );
      await Future<void>.delayed(const Duration(milliseconds: 450));

      expect(syncService.syncCalls, isEmpty);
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
      await service.start();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(errorReporter.logCalls, greaterThanOrEqualTo(1));
      expect(service.isRunning.value, true);
    });
  });
}
