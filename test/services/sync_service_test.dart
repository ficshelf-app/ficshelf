import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/models/supabase_fic_shelf.dart';
import 'package:ficshelf/models/supabase_shelf.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter_test/flutter_test.dart';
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

void main() {
  late Database db;
  late MockSupabaseHttpClient mockHttpClient;
  late SupabaseClient supabase;
  late RecordingErrorReporter errorReporter;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = createInMemoryDatabase();
    mockHttpClient = MockSupabaseHttpClient();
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

  Future<void> seedAuthUser(String userId) async {
    final user = User(
      id: userId,
      appMetadata: const {},
      userMetadata: const {},
      aud: 'authenticated',
      email: '$userId@example.com',
      createdAt: DateTime(2024, 1, 1).toIso8601String(),
    );

    await supabase.auth.setInitialSession(
      jsonEncode({
        'access_token': 'token',
        'refresh_token': 'refresh',
        'token_type': 'bearer',
        'user': user.toJson(),
      }),
    );
  }

  group('SyncService reconciliation', () {
    test(
      'downloads remote fics, shelves, and assignments into an empty local database',
      () async {
        final service = await SyncService.create(
          db.ficsDao,
          db.shelvesDao,
          supabase,
          errorReporter,
        );

        await supabase
            .from('fics')
            .insert(
              createTestSupabaseFic(
                id: 'remote-fic',
                userId: 'user-1',
                title: 'Remote Fic',
              ).toJson(),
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
        expect(
          (await db.shelvesDao.getAllShelves().get()).single.id,
          'remote-shelf',
        );
        expect(
          (await db.shelvesDao.queryShelvesForFic('remote-fic').get())
              .single
              .id,
          'remote-shelf',
        );
        expect(service.lastSyncAt.value, isNotNull);
      },
    );

    test(
      'uploads local fics, shelves, and assignments into an empty remote database',
      () async {
        final service = await SyncService.create(
          db.ficsDao,
          db.shelvesDao,
          supabase,
          errorReporter,
        );

        final fic = await db.ficsDao.createFic(
          createTestFicsCompanion(id: 'local-fic', title: 'Local'),
        );
        final shelf = await db.shelvesDao.createShelf(
          createTestShelfCompanion(
            id: const Value('local-shelf'),
            name: 'Local Shelf',
          ),
        );
        await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);

        final syncedCount = await service.sync('user-1');
        final remoteFics = await supabase
            .from('fics')
            .select()
            .eq('id', 'local-fic');
        final remoteShelves = await supabase
            .from('shelves')
            .select()
            .eq('id', 'local-shelf');
        final remoteAssignments = await supabase
            .from('fic_shelves')
            .select()
            .eq('fic_id', 'local-fic')
            .eq('shelf_id', 'local-shelf');

        expect(syncedCount, 3);
        expect(remoteFics.single['title'], 'Local');
        expect(remoteShelves.single['name'], 'Local Shelf');
        expect(remoteAssignments.single['is_deleted'], false);
      },
    );

    test('returns zero when syncing the same converged state twice', () async {
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
        supabase,
        errorReporter,
      );

      final fic = await db.ficsDao.createFic(
        createTestFicsCompanion(id: 'local-fic', title: 'Local'),
      );
      final shelf = await db.shelvesDao.createShelf(
        createTestShelfCompanion(
          id: const Value('local-shelf'),
          name: 'Local Shelf',
        ),
      );
      await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);

      expect(await service.sync('user-1'), 3);
      expect(await service.sync('user-1'), 0);
    });

    test(
      'prefers the newer modifiedAt value when the same fic changed on both sides',
      () async {
        final service = await SyncService.create(
          db.ficsDao,
          db.shelvesDao,
          supabase,
          errorReporter,
        );
        final older = DateTime.utc(2024, 1, 1);
        final newer = DateTime.utc(2024, 2, 1);

        await db.ficsDao.createFic(
          createTestFicsCompanion(
            id: 'fic-1',
            title: 'Local Winner',
            modifiedAt: newer,
          ),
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
      },
    );

    test(
      'prefers the remote record when modifiedAt timestamps are equal',
      () async {
        final service = await SyncService.create(
          db.ficsDao,
          db.shelvesDao,
          supabase,
          errorReporter,
        );
        final timestamp = DateTime.utc(2024, 3, 1);

        await db.ficsDao.createFic(
          createTestFicsCompanion(
            id: 'fic-1',
            title: 'Local Title',
            modifiedAt: timestamp,
          ),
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
      },
    );

    test('remote shelves without created_at converge after one sync', () async {
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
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
        supabase,
        errorReporter,
      );
      final older = DateTime.utc(2024, 4, 1);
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
          .insert(
            createTestSupabaseFic(
              id: 'fic-1',
              userId: 'user-1',
              modifiedAt: older,
            ).toJson(),
          );
      await supabase
          .from('shelves')
          .insert(
            SupabaseShelf.fromShelf(
              createTestShelf(
                id: 'shelf-1',
                name: 'Shelf',
                modifiedAt: newer,
                isDeleted: true,
              ),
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
      final visibleAssignments = await db.shelvesDao
          .queryShelvesForFic('fic-1')
          .get();
      final allShelves = await db.shelvesDao.getAllShelvesForSync();
      final allAssignments = await db.shelvesDao.getAllFicShelvesForSync();

      expect(syncedCount, greaterThanOrEqualTo(2));
      expect(visibleShelves, isEmpty);
      expect(visibleAssignments, isEmpty);
      expect(allShelves.single.isDeleted, true);
      expect(allAssignments.single.isDeleted, true);
    });

    test(
      're-adding a removed assignment revives the tombstoned join row',
      () async {
        final service = await SyncService.create(
          db.ficsDao,
          db.shelvesDao,
          supabase,
          errorReporter,
        );

        final fic = await db.ficsDao.createFic(
          createTestFicsCompanion(id: 'fic-1', title: 'Fic'),
        );
        final shelf = await db.shelvesDao.createShelf(
          createTestShelfCompanion(id: const Value('shelf-1'), name: 'Shelf'),
        );

        await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);
        await service.sync('user-1');
        await db.shelvesDao.removeFicFromShelf(fic.id, shelf.id);
        await (db.update(db.ficShelves)
              ..where((t) => t.ficId.equals(fic.id))
              ..where((t) => t.shelfId.equals(shelf.id)))
            .write(
              FicShelfCompanion(modifiedAt: Value(DateTime.utc(2024, 5, 1))),
            );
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
        expect(
          (await db.shelvesDao.queryShelvesForFic(fic.id).get()).single.id,
          shelf.id,
        );
        expect(remoteAssignments.single['is_deleted'], false);
      },
    );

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
        failingSupabase,
        errorReporter,
      );

      final syncedCount = await service.sync('user-1');

      expect(syncedCount, 0);
      expect(errorReporter.logCalls, 1);
      expect(service.isSyncing.value, false);
    });
  });

  group('SyncService destructive helpers', () {
    test(
      'permanent fic delete clears local assignments before deleting the fic',
      () async {
        await seedAuthUser('user-1');
        final service = await SyncService.create(
          db.ficsDao,
          db.shelvesDao,
          supabase,
          errorReporter,
        );

        final fic = await db.ficsDao.createFic(
          createTestFicsCompanion(id: 'fic-a', title: 'A'),
        );
        final shelf = await db.shelvesDao.createShelf(
          createTestShelfCompanion(id: const Value('shelf-a'), name: 'Shelf A'),
        );
        await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);
        await supabase
            .from('fics')
            .insert(
              createTestSupabaseFic(id: 'fic-a', userId: 'user-1').toJson(),
            );

        await service.permanentlyDeleteFic(fic.id);

        expect(await db.ficsDao.queryFic(fic.id).getSingleOrNull(), isNull);
        expect(await db.shelvesDao.getAllFicShelvesForSync(), isEmpty);
        expect(await supabase.from('fics').select().eq('id', 'fic-a'), isEmpty);
      },
    );

    test('clearSyncState resets the stored sync timestamp', () async {
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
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
}
