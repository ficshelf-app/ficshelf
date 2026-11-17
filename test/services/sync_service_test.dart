import 'dart:async';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/network/dto/supabase_fic_shelf.dart';
import 'package:ficshelf/core/network/dto/supabase_milestone_unlock.dart';
import 'package:ficshelf/core/network/dto/supabase_shelf.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show BaseRequest, Request, StreamedResponse;
import 'package:mock_supabase_http_client/mock_supabase_http_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/test_harness.dart';

class RecordingErrorReporter extends ErrorReporter {
  int logCalls = 0;

  @override
  void log(dynamic error, StackTrace? stackTrace) {
    logCalls++;
  }
}

class RowLimitedHttpClient extends MockSupabaseHttpClient {
  static const maxRows = 1000;

  bool hanging = false;
  int writeRequests = 0;

  @override
  Future<StreamedResponse> send(BaseRequest request) {
    if (hanging) return Completer<StreamedResponse>().future;
    if (request.method == 'DELETE') {
      writeRequests++;
      final unquoted = {
        for (final entry in request.url.queryParameters.entries)
          entry.key: entry.value.startsWith('in.(') ? entry.value.replaceAll('"', '') : entry.value,
      };
      final url = request.url.replace(queryParameters: unquoted);
      return super.send(Request('DELETE', url)..headers.addAll(request.headers));
    }
    if (request.method != 'GET') {
      writeRequests++;
      return super.send(request);
    }

    final requested = int.tryParse(request.url.queryParameters['limit'] ?? '');
    final capped = requested == null || requested > maxRows ? maxRows : requested;
    final url = request.url.replace(
      queryParameters: {...request.url.queryParameters, 'limit': '$capped'},
    );
    return super.send(Request('GET', url)..headers.addAll(request.headers));
  }
}

void main() {
  late Database db;
  late RowLimitedHttpClient mockHttpClient;
  late SupabaseClient supabase;
  late RecordingErrorReporter errorReporter;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = createInMemoryDatabase();
    mockHttpClient = RowLimitedHttpClient();
    supabase = SupabaseClient(
      'https://test.supabase.co',
      'test-anon-key',
      httpClient: mockHttpClient,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    errorReporter = RecordingErrorReporter();
  });

  tearDown(() async {
    await db.close();
    mockHttpClient.reset();
  });

  group('SyncService reconciliation', () {
    test('downloads remote fics, shelves, and assignments into an empty local database', () async {
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
        db.milestonesDao,
        supabase,
        errorReporter,
      );

      await supabase
          .from('fics')
          .insert(
            createTestSupabaseFic(id: 'remote-fic', userId: 'user-1', title: 'Remote Fic').toJson(),
          );
      await supabase
          .from('shelves')
          .insert(
            SupabaseShelf.fromShelf(
              createTestShelf(id: 'remote-shelf', name: 'Remote Shelf'),
              'user-1',
            ).toJson(),
          );
      await supabase
          .from('fic_shelves')
          .insert(
            SupabaseFicShelf(
              ficId: 'remote-fic',
              shelfId: 'remote-shelf',
              userId: 'user-1',
              modifiedAt: DateTime.now().toUtc(),
              isDeleted: false,
            ).toJson(),
          );

      final syncedCount = await service.sync('user-1');

      expect(syncedCount, 3);
      expect((await db.select(db.fics).get()).single.id, 'remote-fic');
      expect((await db.shelvesDao.getAllShelves().get()).single.id, 'remote-shelf');
      expect(
        (await db.shelvesDao.queryShelvesForFic('remote-fic').get()).single.id,
        'remote-shelf',
      );
      expect(service.lastSyncAt.value, isNotNull);
    });

    test('downloads every remote fic past the row limit', () async {
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
        db.milestonesDao,
        supabase,
        errorReporter,
      );
      const total = RowLimitedHttpClient.maxRows + 1;
      await supabase.from('fics').insert([
        for (var i = 0; i < total; i++)
          createTestSupabaseFic(
            id: 'fic-${i.toString().padLeft(4, '0')}',
            userId: 'user-1',
          ).toJson(),
      ]);

      await service.sync('user-1');

      expect(await db.select(db.fics).get(), hasLength(total));
    });

    test('uploads large pushes in chunks', () async {
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
        db.milestonesDao,
        supabase,
        errorReporter,
      );
      await db.batch((batch) {
        batch.insertAll(db.fics, [
          for (var i = 0; i < 1200; i++) createTestFicsCompanion(id: 'fic-$i'),
        ]);
      });

      await service.sync('user-1');

      expect(mockHttpClient.writeRequests, 3);
      expect(await supabase.from('fics').select().range(1000, 1999), hasLength(200));
    });

    testWidgets('times out a hung request and recovers for the next sync', (tester) async {
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
        db.milestonesDao,
        supabase,
        errorReporter,
      );
      mockHttpClient.hanging = true;

      final hung = service.sync('user-1');
      await tester.pump();
      expect(service.isSyncing.value, true);
      await tester.pump(const Duration(seconds: 31));
      await hung;

      expect(service.isSyncing.value, false);
      expect(service.lastError.value, isNotNull);
      expect(errorReporter.logCalls, 1);

      mockHttpClient.hanging = false;
      await tester.runAsync(() => service.sync('user-1'));
      expect(service.lastError.value, isNull);
    });

    test('uploads local fics, shelves, and assignments into an empty remote database', () async {
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
        db.milestonesDao,
        supabase,
        errorReporter,
      );

      final fic = await db.ficsDao.createFic(
        createTestFicsCompanion(id: 'local-fic', title: 'Local'),
      );
      final shelf = await db.shelvesDao.createShelf(
        createTestShelfCompanion(id: const Value('local-shelf'), name: 'Local Shelf'),
      );
      await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);

      final syncedCount = await service.sync('user-1');
      final remoteFics = await supabase.from('fics').select().eq('id', 'local-fic');
      final remoteShelves = await supabase.from('shelves').select().eq('id', 'local-shelf');
      final remoteAssignments = await supabase
          .from('fic_shelves')
          .select()
          .eq('fic_id', 'local-fic')
          .eq('shelf_id', 'local-shelf');

      expect(syncedCount, 3);
      expect(remoteFics.single['title'], 'Local');
      expect(remoteShelves.single['name'], 'Local Shelf');
      expect(remoteAssignments.single['is_deleted'], false);
    });

    test('returns zero when syncing the same converged state twice', () async {
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
        db.milestonesDao,
        supabase,
        errorReporter,
      );

      final fic = await db.ficsDao.createFic(
        createTestFicsCompanion(id: 'local-fic', title: 'Local'),
      );
      final shelf = await db.shelvesDao.createShelf(
        createTestShelfCompanion(id: const Value('local-shelf'), name: 'Local Shelf'),
      );
      await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);

      expect(await service.sync('user-1'), 3);
      expect(await service.sync('user-1'), 0);
    });

    test('prefers the newer modifiedAt value when the same fic changed on both sides', () async {
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
        db.milestonesDao,
        supabase,
        errorReporter,
      );
      final older = DateTime.utc(2024);
      final newer = DateTime.utc(2024, 2);

      await db.ficsDao.createFic(
        createTestFicsCompanion(id: 'fic-1', title: 'Local Winner', modifiedAt: newer),
      );
      await supabase
          .from('fics')
          .insert(
            createTestSupabaseFic(
              id: 'fic-1',
              userId: 'user-1',
              title: 'Remote Loser',
              modifiedAt: older,
            ).toJson(),
          );

      final syncedCount = await service.sync('user-1');
      final remote = await supabase.from('fics').select().eq('id', 'fic-1');

      expect(syncedCount, 1);
      expect(remote.single['title'], 'Local Winner');
    });

    test('prefers the remote record when modifiedAt timestamps are equal', () async {
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
        db.milestonesDao,
        supabase,
        errorReporter,
      );
      final timestamp = DateTime.utc(2024, 3);

      await db.ficsDao.createFic(
        createTestFicsCompanion(id: 'fic-1', title: 'Local Title', modifiedAt: timestamp),
      );
      await supabase
          .from('fics')
          .insert(
            createTestSupabaseFic(
              id: 'fic-1',
              userId: 'user-1',
              title: 'Remote Title',
              modifiedAt: timestamp,
            ).toJson(),
          );

      final syncedCount = await service.sync('user-1');
      final local = await db.ficsDao.queryFic('fic-1').getSingleOrNull();

      expect(syncedCount, 1);
      expect(local?.title, 'Remote Title');
    });

    test('remote shelves without created_at converge after one sync', () async {
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
        db.milestonesDao,
        supabase,
        errorReporter,
      );
      final modifiedAt = DateTime.utc(2024, 3, 2);

      await supabase.from('shelves').insert({
        'id': 'shelf-1',
        'user_id': 'user-1',
        'name': 'Legacy Shelf',
        'modified_at': modifiedAt.toIso8601String(),
        'is_deleted': false,
      });

      expect(await service.sync('user-1'), 1);
      expect(await service.sync('user-1'), 0);
    });

    test('applies remote shelf and assignment tombstones locally', () async {
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
        db.milestonesDao,
        supabase,
        errorReporter,
      );
      final older = DateTime.utc(2024, 4);
      final newer = DateTime.utc(2024, 4, 2);

      await db.ficsDao.createFic(
        createTestFicsCompanion(id: 'fic-1', title: 'Fic', modifiedAt: older),
      );
      await db.shelvesDao.createShelf(
        createTestShelfCompanion(
          id: const Value('shelf-1'),
          name: 'Shelf',
          modifiedAt: Value(older),
        ),
      );
      await db.shelvesDao.assignFicToShelf('fic-1', 'shelf-1');
      await (db.update(db.ficShelves)
            ..where((t) => t.ficId.equals('fic-1'))
            ..where((t) => t.shelfId.equals('shelf-1')))
          .write(FicShelfCompanion(modifiedAt: Value(older)));

      await supabase
          .from('fics')
          .insert(createTestSupabaseFic(id: 'fic-1', userId: 'user-1', modifiedAt: older).toJson());
      await supabase
          .from('shelves')
          .insert(
            SupabaseShelf.fromShelf(
              createTestShelf(id: 'shelf-1', name: 'Shelf', modifiedAt: newer, isDeleted: true),
              'user-1',
            ).toJson(),
          );
      await supabase
          .from('fic_shelves')
          .insert(
            SupabaseFicShelf(
              ficId: 'fic-1',
              shelfId: 'shelf-1',
              userId: 'user-1',
              modifiedAt: newer,
              isDeleted: true,
            ).toJson(),
          );

      final syncedCount = await service.sync('user-1');
      final visibleShelves = await db.shelvesDao.getAllShelves().get();
      final visibleAssignments = await db.shelvesDao.queryShelvesForFic('fic-1').get();
      final allShelves = await db.shelvesDao.getAllShelvesForSync();
      final allAssignments = await db.shelvesDao.getAllFicShelvesForSync();

      expect(syncedCount, greaterThanOrEqualTo(2));
      expect(visibleShelves, isEmpty);
      expect(visibleAssignments, isEmpty);
      expect(allShelves.single.isDeleted, true);
      expect(allAssignments.single.isDeleted, true);
    });

    test('re-adding a removed assignment revives the tombstoned join row', () async {
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
        db.milestonesDao,
        supabase,
        errorReporter,
      );

      final fic = await db.ficsDao.createFic(createTestFicsCompanion(id: 'fic-1', title: 'Fic'));
      final shelf = await db.shelvesDao.createShelf(
        createTestShelfCompanion(id: const Value('shelf-1'), name: 'Shelf'),
      );

      await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);
      await service.sync('user-1');
      await db.shelvesDao.removeFicFromShelf(fic.id, shelf.id);
      await (db.update(db.ficShelves)
            ..where((t) => t.ficId.equals(fic.id))
            ..where((t) => t.shelfId.equals(shelf.id)))
          .write(FicShelfCompanion(modifiedAt: Value(DateTime.utc(2024, 5))));
      await service.sync('user-1');
      await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);
      await (db.update(db.ficShelves)
            ..where((t) => t.ficId.equals(fic.id))
            ..where((t) => t.shelfId.equals(shelf.id)))
          .write(
            FicShelfCompanion(
              modifiedAt: Value(DateTime.utc(2024, 5, 2)),
              isDeleted: const Value(false),
            ),
          );

      final syncedCount = await service.sync('user-1');
      final allAssignments = await db.shelvesDao.getAllFicShelvesForSync();
      final remoteAssignments = await supabase
          .from('fic_shelves')
          .select()
          .eq('fic_id', fic.id)
          .eq('shelf_id', shelf.id);

      expect(syncedCount, 1);
      expect(allAssignments.single.isDeleted, false);
      expect((await db.shelvesDao.queryShelvesForFic(fic.id).get()).single.id, shelf.id);
      expect(remoteAssignments.single['is_deleted'], false);
    });

    test('logs and swallows sync failures', () async {
      final errorClient = MockSupabaseHttpClient(
        postgrestExceptionTrigger: (_, table, _, type) {
          if (table == 'fics' && '$type'.contains('select')) {
            throw const PostgrestException(message: 'boom', code: '500');
          }
        },
      );
      final failingSupabase = SupabaseClient(
        'https://test.supabase.co',
        'test-anon-key',
        httpClient: errorClient,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
        db.milestonesDao,
        failingSupabase,
        errorReporter,
      );

      final syncedCount = await service.sync('user-1');

      expect(syncedCount, 0);
      expect(errorReporter.logCalls, 1);
      expect(service.isSyncing.value, false);
    });
  });

  group('SyncService milestone unlocks', () {
    test('merges unlocks by union and converges after one sync', () async {
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
        db.milestonesDao,
        supabase,
        errorReporter,
      );
      await db.milestonesDao.insertUnlocks(['fics_1'], DateTime.utc(2024, 3));
      await supabase
          .from('milestone_unlocks')
          .insert(
            SupabaseMilestoneUnlock(
              milestoneId: 'fics_1',
              userId: 'user-1',
              unlockedAt: DateTime.utc(2024),
              seenAt: DateTime.utc(2024, 2),
              modifiedAt: DateTime.utc(2024, 2),
            ).toJson(),
          );

      expect(await service.sync('user-1'), 2);

      final local = (await db.milestonesDao.queryUnlocks().get()).single;
      // the mock upserts by `id` only, so the merged row is appended after the original
      final remote = (await supabase.from('milestone_unlocks').select()).last;
      expect(local.unlockedAt.isAtSameMomentAs(DateTime.utc(2024)), isTrue);
      expect(local.seenAt!.isAtSameMomentAs(DateTime.utc(2024, 2)), isTrue);
      expect(local.modifiedAt.isAtSameMomentAs(DateTime.utc(2024, 3)), isTrue);
      expect(DateTime.parse(remote['unlocked_at'] as String), DateTime.utc(2024));
      expect(DateTime.parse(remote['seen_at'] as String), DateTime.utc(2024, 2));
      expect(DateTime.parse(remote['modified_at'] as String), DateTime.utc(2024, 3));
      expect(await service.sync('user-1'), 0);
    });
  });

  group('SyncService purge tombstones', () {
    late Database otherDb;

    Future<SyncService> serviceFor(Database database) => SyncService.create(
      database.ficsDao,
      database.shelvesDao,
      database.milestonesDao,
      supabase,
      errorReporter,
    );

    setUp(() {
      otherDb = createInMemoryDatabase();
    });

    tearDown(() async {
      await otherDb.close();
    });

    test('a purge on one device removes the fic from the other and stays gone', () async {
      final deviceA = await serviceFor(db);
      final deviceB = await serviceFor(otherDb);
      final shelf = await db.shelvesDao.createShelf(createTestShelfCompanion());
      final fic = await db.ficsDao.createFic(createTestFicsCompanion(title: 'Doomed'));
      await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);
      await deviceA.sync('user-1');
      await deviceB.sync('user-1');
      expect(await otherDb.ficsDao.getAllFicsForSync(), hasLength(1));

      await db.ficsDao.deleteFic(fic.id);
      await db.ficsDao.permanentlyDeleteFic(fic.id);
      await deviceA.sync('user-1');
      await deviceB.sync('user-1');
      await deviceA.sync('user-1');

      expect(await supabase.from('fics').select(), isEmpty);
      expect(await supabase.from('purged_fics').select(), hasLength(1));
      expect(await otherDb.ficsDao.getAllFicsForSync(), isEmpty);
      expect(await otherDb.shelvesDao.getAllFicShelvesForSync(), isEmpty);
      expect(await otherDb.ficsDao.getAllPurgesForSync(), hasLength(1));
      expect(await db.ficsDao.getAllFicsForSync(), isEmpty);
      expect(await deviceB.sync('user-1'), 0);
    });

    test('a newer local edit does not re-upload a fic purged elsewhere', () async {
      final service = await serviceFor(db);
      await db.ficsDao.createFic(createTestFicsCompanion(id: 'fic-z'));
      await supabase
          .from('fics')
          .insert(
            createTestSupabaseFic(
              id: 'fic-z',
              userId: 'user-1',
              modifiedAt: DateTime.utc(2020),
            ).toJson(),
          );
      await supabase.from('purged_fics').insert({
        'fic_id': 'fic-z',
        'user_id': 'user-1',
        'purged_at': DateTime.now().toUtc().toIso8601String(),
      });

      await service.sync('user-1');

      expect(await supabase.from('fics').select(), isEmpty);
      expect(await db.ficsDao.getAllFicsForSync(), isEmpty);
    });

    test('a purge made offline reaches the remote on the next sync', () async {
      final service = await serviceFor(db);
      await supabase
          .from('fics')
          .insert(createTestSupabaseFic(id: 'fic-y', userId: 'user-1').toJson());
      await service.sync('user-1');
      await db.ficsDao.permanentlyDeleteFic('fic-y');
      expect(await supabase.from('fics').select(), hasLength(1));

      await service.sync('user-1');

      expect(service.lastError.value, isNull);
      expect(await supabase.from('fics').select(), isEmpty);
    });
  });

  group('SyncService destructive helpers', () {
    test('clearSyncState resets the stored sync timestamp', () async {
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
        db.milestonesDao,
        supabase,
        errorReporter,
      );
      await service.sync('user-1');

      await service.clearSyncState();

      final prefs = await SharedPreferences.getInstance();
      expect(service.lastSyncAt.value, isNull);
      expect(prefs.getString('last_sync_at'), isNull);
    });
  });

  group('SyncService remote apply guard', () {
    test('isApplyingRemoteChanges is true only while applying, and false after', () async {
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
        db.milestonesDao,
        supabase,
        errorReporter,
      );
      final observed = <bool>[];
      // Poll from a table-update listener, which is exactly the signal
      // AutoSyncService uses to decide whether a local write is our own.
      final subscription = db.ficsDao.attachedDatabase.tableUpdates().listen((_) {
        observed.add(service.isApplyingRemoteChanges);
      });

      await supabase
          .from('fics')
          .insert(
            createTestSupabaseFic(id: 'applied-fic', userId: 'user-1', title: 'Applied').toJson(),
          );
      await service.sync('user-1');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await subscription.cancel();

      expect(service.isApplyingRemoteChanges, isFalse);
      // Every notification observed while the apply was running must have seen
      // the guard closed, so AutoSyncService would never re-trigger on it.
      expect(observed, isNotEmpty);
      expect(observed.every((isApplying) => isApplying), isTrue);
    });
  });
}
