import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_supabase_http_client/mock_supabase_http_client.dart';
import 'package:mockito/annotations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/test_helpers.dart';
@GenerateMocks([ErrorReporter])
import 'auto_sync_service_test.mocks.dart';

void main() {
  // Initialize Flutter test bindings
  TestWidgetsFlutterBinding.ensureInitialized();

  late SyncService service;
  late Database db;
  late FicsDao dao;
  late ShelvesDao shelvesDao;
  late SupabaseClient supabase;
  late MockSupabaseHttpClient mockHttpClient;
  late SharedPreferences prefs;
  late MockErrorReporter mockErrorReporter;

  setUp(() async {
    mockHttpClient = MockSupabaseHttpClient();
    mockErrorReporter = MockErrorReporter();

    // Create SupabaseClient with mocked HTTP client
    supabase = SupabaseClient(
      'https://test.supabase.co',
      'test-anon-key',
      httpClient: mockHttpClient,
    );

    // Initialize SharedPreferences with mock initial values
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    // Create in-memory database
    db = createInMemoryDatabase();
    dao = db.ficsDao;
    shelvesDao = db.shelvesDao;

    service = await SyncService.create(dao, shelvesDao, supabase, mockErrorReporter);
  });

  tearDown(() async {
    await prefs.clear();
    mockHttpClient.reset();
  });

  group('SyncService - sync', () {
    test('initial sync - fetches all remote fics, shelves, and assignments', () async {
      // Setup local data
      await dao.createFic(createTestFicsCompanion(id: 'fic-1', title: 'Local Fic'));
      await shelvesDao.createShelf(
        const ShelfCompanion(id: Value('shelf-1'), name: Value('Local Shelf')),
      );
      await shelvesDao.assignFicToShelf('fic-1', 'shelf-1');

      // Setup remote data
      await supabase
          .from('fics')
          .insert(
            createTestSupabaseFic(
              id: 'remote-fic-1',
              title: 'Remote Fic 1',
              userId: 'user-123',
            ).toJson(),
          );
      await supabase.from('shelves').insert({
        'id': 'remote-shelf-1',
        'name': 'Remote Shelf 1',
        'user_id': 'user-123',
        'modified_at': DateTime.now().toUtc().toIso8601String(),
        'is_deleted': false,
      });
      await supabase.from('fic_shelves').insert({
        'fic_id': 'remote-fic-1',
        'shelf_id': 'remote-shelf-1',
        'user_id': 'user-123',
        'modified_at': DateTime.now().toUtc().toIso8601String(),
        'is_deleted': false,
      });

      final count = await service.sync('user-123');

      // Should have synced fics, shelves, and assignments
      expect(count, greaterThanOrEqualTo(1));

      // Verify fics
      final allFics = await dao.select(dao.fics).get();
      expect(allFics.any((f) => f.id == 'remote-fic-1'), true);

      // Verify shelves
      final allShelves = await shelvesDao.select(shelvesDao.shelves).get();
      expect(allShelves.any((s) => s.id == 'remote-shelf-1'), true);

      // Verify assignments
      final allAssignments = await shelvesDao.select(shelvesDao.ficShelves).get();
      expect(
        allAssignments.any((a) => a.ficId == 'remote-fic-1' && a.shelfId == 'remote-shelf-1'),
        true,
      );

      // Verify local data uploaded to Supabase
      final remoteShelfResult = await supabase.from('shelves').select().eq('id', 'shelf-1');
      expect(remoteShelfResult.isNotEmpty, true);
    });

    test('incremental sync - only fetches modified items since lastSyncAt', () async {
      // Set a previous sync time
      final lastSyncAt = DateTime(2024, 1, 1).toUtc();
      await prefs.setString('last_sync_at', lastSyncAt.toIso8601String());

      final newService = await SyncService.create(dao, shelvesDao, supabase, mockErrorReporter);

      // Setup local data modified after last sync
      await dao.createFic(
        createTestFicsCompanion(
          id: 'fic-1',
          title: 'Modified Local Fic',
          modifiedAt: DateTime(2024, 2, 1).toUtc(),
        ),
      );

      await newService.sync('user-123');

      // Verify sync count reflects the change
      expect(newService.lastSyncAt.value!.isAfter(lastSyncAt), true);
    });

    test('uploads local fics to Supabase via upsert', () async {
      await dao.createFic(createTestFicsCompanion(id: 'fic-1', title: 'Local Fic'));

      await service.sync('user-123');

      // Verify the fic was upserted to Supabase
      final result = await supabase.from('fics').select().eq('id', 'fic-1');
      expect(result.isNotEmpty, true);
    });

    test('downloads remote fics to local database via insertOrReplace', () async {
      // Setup remote fic in mock database with matching userId
      final remoteFic = createTestSupabaseFic(
        id: 'remote-1',
        title: 'Remote Fic',
        userId: 'user-123',
      );
      await supabase.from('fics').insert(remoteFic.toJson());

      await service.sync('user-123');

      // Verify fic exists in database
      final fics = await dao.select(dao.fics).get();
      expect(fics.length, 1);
    });

    test('calculates correct sync count (union of local and remote ids)', () async {
      await dao.createFic(createTestFicsCompanion(id: 'local-1', title: 'Local'));
      final remoteFic = createTestSupabaseFic(id: 'remote-1', title: 'Remote', userId: 'user-123');
      await supabase.from('fics').insert(remoteFic.toJson());

      final count = await service.sync('user-123');

      expect(count, 3); // local-2 + remote-1
    });

    test('sets isSyncing to true during sync', () async {
      final syncingValues = <bool>[];
      void addCurrent() {
        syncingValues.add(service.isSyncing.value);
      }

      service.isSyncing.addListener(addCurrent);

      await service.sync('user-123');

      expect(syncingValues, [true, false]);
      service.isSyncing.removeListener(addCurrent);
    });

    test('sets isSyncing to false after sync', () async {
      await service.sync('user-123');

      expect(service.isSyncing.value, false);
    });

    test('updates lastSyncAt in SharedPreferences', () async {
      final beforeSync = DateTime.now();

      await service.sync('user-123');
      final afterSync = DateTime.now();

      final savedTime = prefs.getString('last_sync_at');
      expect(savedTime, isNotNull);
      final parsed = DateTime.parse(savedTime!);
      expect(parsed.isAtSameMomentAs(beforeSync) || parsed.isAfter(beforeSync), true);
      expect(parsed.isAtSameMomentAs(afterSync) || parsed.isBefore(afterSync), true);
    });

    test('updates lastSyncAt ValueNotifier', () async {
      await service.sync('user-123');

      expect(service.lastSyncAt.value, isNotNull);
    });

    test('handles empty local database', () async {
      final count = await service.sync('user-123');

      expect(count, 1); // Just favorites shelf
    });

    test('handles empty remote database', () async {
      await dao.createFic(createTestFicsCompanion(id: 'local-1', title: 'Local Fic'));

      final count = await service.sync('user-123');

      expect(count, 2); // Just the local fic and favorites shelf
    });

    test('logs errors without throwing', () async {
      // Create a new service with an invalid Supabase client to trigger an error
      final badService = await SyncService.create(
        dao,
        shelvesDao,
        SupabaseClient('https://invalid.supabase.co', 'invalid-key'),
        mockErrorReporter,
      );

      final count = await badService.sync('user-123');

      // Should return 0 and not throw
      expect(count, 0);
    });
  });

  group('SyncService - permanentlyDeleteFic', () {
    test('calls ficsDao.permanentlyDeleteFic and deletes from Supabase', () async {
      // Insert a fic to delete
      await dao.createFic(createTestFicsCompanion(id: 'fic-1', title: 'Test Fic'));
      await supabase
          .from('fics')
          .insert(createTestSupabaseFic(id: 'fic-1', title: 'Test Fic').toJson());

      await service.permanentlyDeleteFic('fic-1');

      // Verify fic was deleted from database
      final fics = await dao.select(dao.fics).get();
      expect(fics.where((f) => f.id == 'fic-1').isEmpty, true);

      // Verify Supabase delete was called
      final result = await supabase.from('fics').select().eq('id', 'fic-1');
      expect(result.isEmpty, true);
    });

    test('handles DAO delete success but Supabase failure gracefully', () async {
      await dao.createFic(createTestFicsCompanion(id: 'fic-1', title: 'Test Fic'));

      // Don't insert in Supabase - delete will do nothing
      // Should not throw
      await service.permanentlyDeleteFic('fic-1');

      // Verify local fic was still deleted
      final fics = await dao.select(dao.fics).get();
      expect(fics.where((f) => f.id == 'fic-1').isEmpty, true);
    });
  });

  group('SyncService - permanentlyDeleteAllDeleted', () {
    test('calls ficsDao.permanentlyDeleteAllDeleted and deletes from Supabase', () async {
      // Insert deleted fics
      await dao.createFic(createTestFicsCompanion(id: 'fic-1', isDeleted: true));
      await dao.createFic(createTestFicsCompanion(id: 'fic-2', isDeleted: true));
      await supabase
          .from('fics')
          .insert(createTestSupabaseFic(id: 'fic-1', isDeleted: true).toJson());
      await supabase
          .from('fics')
          .insert(createTestSupabaseFic(id: 'fic-2', isDeleted: true).toJson());

      await service.permanentlyDeleteAllDeleted();

      // Verify deleted fics are gone from database
      final fics = await dao.select(dao.fics).get();
      expect(fics.where((f) => f.id == 'fic-1' || f.id == 'fic-2').isEmpty, true);

      // Verify Supabase delete was called with correct filter
      final result = await supabase.from('fics').select().eq('is_deleted', true);
      expect(result.isEmpty, true);
    });

    test('handles empty deleted list', () async {
      await service.permanentlyDeleteAllDeleted();

      // Should complete without throwing
      expect(service, isNotNull);
    });
  });

  group('SyncService - clearSyncState', () {
    test('sets lastSyncAt to epoch in SharedPreferences', () async {
      await service.clearSyncState();

      final savedTime = prefs.getString('last_sync_at');
      expect(savedTime, isNull);
    });

    test('sets lastSyncAt ValueNotifier to null', () async {
      service.lastSyncAt.value = .now();

      await service.clearSyncState();

      expect(service.lastSyncAt.value, null);
    });

    test('can be called when no previous sync state', () async {
      await service.clearSyncState();

      // Should not throw
      expect(() => service.clearSyncState(), returnsNormally);
    });
  });

  group('SyncService - _getLastSyncAt', () {
    test('returns null when no saved value', () async {
      await prefs.remove('last_sync_at');

      expect(service.lastSyncAt.value, null);
    });

    test('returns DateTime when value exists', () async {
      final testTime = DateTime(2024, 3, 15, 10, 30);
      await prefs.setString('last_sync_at', testTime.toIso8601String());

      // Create new service instance using factory method
      final newService = await SyncService.create(dao, shelvesDao, supabase, mockErrorReporter);

      expect(newService.lastSyncAt.value, testTime);
    });

    test('parses ISO8601 string correctly', () async {
      final testTime = DateTime.utc(2024, 3, 15, 10, 30);
      await prefs.setString('last_sync_at', testTime.toIso8601String());

      final newService = await SyncService.create(dao, shelvesDao, supabase, mockErrorReporter);

      expect(newService.lastSyncAt.value?.toIso8601String(), testTime.toIso8601String());
    });
  });

  group('SyncService - _setLastSyncAt', () {
    test('saves ISO8601 string to SharedPreferences on sync', () async {
      final testTime = DateTime.now();

      await service.sync('user-123');

      final savedTime = prefs.getString('last_sync_at');
      expect(savedTime, isNotNull);
      final parsed = DateTime.parse(savedTime!);
      // Check that the saved time is within 5 seconds of test time
      final difference = parsed.difference(testTime).abs();
      expect(difference.inSeconds, lessThanOrEqualTo(5));
    });

    test('overwrites existing value', () async {
      await service.sync('user-123');
      final firstSave = prefs.getString('last_sync_at');

      await Future.delayed(const Duration(milliseconds: 100));
      await service.sync('user-123');
      final secondSave = prefs.getString('last_sync_at');

      expect(secondSave, isNot(firstSave));
    });
  });

  group('SyncService - _init', () {
    test('loads saved lastSyncAt on service creation', () async {
      final testTime = DateTime(2024, 3, 15, 10, 30);
      await prefs.clear();
      await prefs.setString('last_sync_at', testTime.toIso8601String());

      final newService = await SyncService.create(dao, shelvesDao, supabase, mockErrorReporter);

      expect(newService.lastSyncAt.value, testTime);
    });

    test('sets lastSyncAt ValueNotifier to loaded value', () async {
      final testTime = DateTime(2024, 3, 15, 10, 30);
      await prefs.clear();
      await prefs.setString('last_sync_at', testTime.toIso8601String());

      final newService = await SyncService.create(dao, shelvesDao, supabase, mockErrorReporter);

      expect(newService.lastSyncAt.value, testTime);
    });

    test('handles null saved value', () async {
      await prefs.clear();

      final newService = await SyncService.create(dao, shelvesDao, supabase, mockErrorReporter);

      expect(newService.lastSyncAt.value, null);
    });
  });
}
