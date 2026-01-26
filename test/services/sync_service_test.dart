import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_supabase_http_client/mock_supabase_http_client.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../helpers/test_helpers.dart';

// Mock classes for testing
class MockGoTrueClient extends Mock implements GoTrueClient {}

class MockUser extends Mock implements User {}

void main() {
  // Initialize Flutter binding for all tests
  TestWidgetsFlutterBinding.ensureInitialized();

  late Database db;
  late MockSupabaseHttpClient mockHttpClient;
  late SupabaseClient mockSupabase;
  late SyncService syncService;
  late SharedPreferences prefs;
  final testUserId = 'test-user-123';

  setUp(() async {
    // Create in-memory database
    db = createTestDatabase();

    // Create mock Supabase client
    mockHttpClient = MockSupabaseHttpClient();
    mockSupabase = SupabaseClient(
      'https://mock.supabase.co',
      'fakeAnonKey',
      httpClient: mockHttpClient,
    );

    // Initialize SharedPreferences
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();

    // Reset sync signals
    isSyncing.value = false;
    lastSyncAt.value = null;

    // Create SyncService
    syncService = SyncService(ficsDao: db.ficsDao, supabase: mockSupabase);
  });

  tearDown(() async {
    // Reset mock client
    mockHttpClient.reset();
    // Close database
    await db.close();
  });

  group('SyncService - Pull Remote Fics', () {
    test('sync() pulls remote fics and inserts them locally', () async {
      // Setup: Insert 2 remote fics in Supabase
      final remoteFic1 = {
        'id': const Uuid().v4(),
        'user_id': testUserId,
        'title': 'Remote Fic 1',
        'author': 'Remote Author 1',
        'words': 50000,
        'status': 'ongoing',
        'read_status': 'reading',
        'tags': '["Action", "Adventure"]',
        'created_at': DateTime(2024, 1, 10).toIso8601String(),
        'updated_at': DateTime(2024, 1, 10).toIso8601String(),
        'added_at': DateTime(2024, 1, 10).toIso8601String(),
        'modified_at': DateTime(2024, 1, 15, 10, 0).toIso8601String(),
        'is_deleted': false,
      };

      final remoteFic2 = {
        'id': const Uuid().v4(),
        'user_id': testUserId,
        'title': 'Remote Fic 2',
        'author': 'Remote Author 2',
        'words': 100000,
        'status': 'complete',
        'read_status': 'completed',
        'tags': '["Romance"]',
        'created_at': DateTime(2024, 1, 11).toIso8601String(),
        'updated_at': DateTime(2024, 1, 11).toIso8601String(),
        'added_at': DateTime(2024, 1, 11).toIso8601String(),
        'modified_at': DateTime(2024, 1, 15, 11, 0).toIso8601String(),
        'is_deleted': false,
      };

      await mockSupabase.from('fics').insert([remoteFic1, remoteFic2]);

      // Local database is empty
      final localFicsBefore = await db.ficsDao.select(db.ficsDao.fics).get();
      expect(localFicsBefore.length, 0);

      // Run sync
      final syncedCount = await syncService.sync(testUserId);

      // Verify: 2 fics synced
      expect(syncedCount, 2);

      // Verify: Fics inserted locally
      final localFicsAfter = await db.ficsDao.select(db.ficsDao.fics).get();
      expect(localFicsAfter.length, 2);
      expect(localFicsAfter[0].title, 'Remote Fic 1');
      expect(localFicsAfter[1].title, 'Remote Fic 2');

      // Verify: lastSyncAt updated
      expect(lastSyncAt.value, isNotNull);
    });

    test('sync() only pulls remote fics modified since last sync', () async {
      // Set lastSyncAt to 1 hour ago
      final lastSyncTime = DateTime.now().subtract(const Duration(hours: 1));
      await prefs.setString('last_sync_at', lastSyncTime.toIso8601String());
      lastSyncAt.value = lastSyncTime;

      // Setup: Insert 3 remote fics with different modification times
      final oldFic = {
        'id': const Uuid().v4(),
        'user_id': testUserId,
        'title': 'Old Fic',
        'author': 'Author',
        'words': 50000,
        'status': 'ongoing',
        'read_status': 'reading',
        'tags': '[]',
        'created_at': DateTime(2024, 1, 10).toIso8601String(),
        'updated_at': DateTime(2024, 1, 10).toIso8601String(),
        'added_at': DateTime(2024, 1, 10).toIso8601String(),
        'modified_at': lastSyncTime.subtract(const Duration(minutes: 30)).toIso8601String(),
        'is_deleted': false,
      };

      final newFic1 = {
        'id': const Uuid().v4(),
        'user_id': testUserId,
        'title': 'New Fic 1',
        'author': 'Author',
        'words': 60000,
        'status': 'ongoing',
        'read_status': 'reading',
        'tags': '[]',
        'created_at': DateTime(2024, 1, 10).toIso8601String(),
        'updated_at': DateTime(2024, 1, 10).toIso8601String(),
        'added_at': DateTime(2024, 1, 10).toIso8601String(),
        'modified_at': DateTime.now().toIso8601String(),
        'is_deleted': false,
      };

      final newFic2 = {
        'id': const Uuid().v4(),
        'user_id': testUserId,
        'title': 'New Fic 2',
        'author': 'Author',
        'words': 70000,
        'status': 'complete',
        'read_status': 'completed',
        'tags': '[]',
        'created_at': DateTime(2024, 1, 10).toIso8601String(),
        'updated_at': DateTime(2024, 1, 10).toIso8601String(),
        'added_at': DateTime(2024, 1, 10).toIso8601String(),
        'modified_at': DateTime.now().toIso8601String(),
        'is_deleted': false,
      };

      await mockSupabase.from('fics').insert([oldFic, newFic1, newFic2]);

      // Run sync
      final syncedCount = await syncService.sync(testUserId);

      // Verify: Only 2 new fics synced (old fic excluded)
      expect(syncedCount, 2);

      // Verify: Only new fics in local database
      final localFics = await db.ficsDao.select(db.ficsDao.fics).get();
      expect(localFics.length, 2);
      expect(localFics.any((f) => f.title == 'New Fic 1'), true);
      expect(localFics.any((f) => f.title == 'New Fic 2'), true);
      expect(localFics.any((f) => f.title == 'Old Fic'), false);
    });
  });

  group('SyncService - Push Local Fics', () {
    test('sync() pushes local fics to Supabase', () async {
      // Setup: Insert 2 local fics
      await db.ficsDao.createFic(
        FicsCompanion.insert(
          title: 'Local Fic 1',
          author: 'Local Author 1',
          words: 50000,
          status: .ongoing,
          readStatus: .unread,
          tags: const Value(''),
          modifiedAt: Value(DateTime(2024, 1, 15, 10, 0)),
          addedAt: Value(DateTime(2024, 1, 15, 9, 0)),
        ),
      );

      await db.ficsDao.createFic(
        FicsCompanion.insert(
          title: 'Local Fic 2',
          author: 'Local Author 2',
          words: 100000,
          status: .ongoing,
          readStatus: .unread,
          tags: const Value(''),
          modifiedAt: Value(DateTime(2024, 1, 15, 11, 0)),
          addedAt: Value(DateTime(2024, 1, 15, 9, 0)),
        ),
      );

      // Supabase is empty
      final remoteFicsBefore = await mockSupabase.from('fics').select();
      expect(remoteFicsBefore.length, 0);

      // Run sync
      final syncedCount = await syncService.sync(testUserId);

      // Verify: 2 fics synced
      expect(syncedCount, 2);

      // Verify: Fics pushed to Supabase
      final remoteFicsAfter = await mockSupabase.from('fics').select();
      expect(remoteFicsAfter.length, 2);
      expect(remoteFicsAfter[0]['title'], 'Local Fic 1');
      expect(remoteFicsAfter[1]['title'], 'Local Fic 2');

      // Verify: user_id set correctly
      expect(remoteFicsAfter[0]['user_id'], testUserId);
      expect(remoteFicsAfter[1]['user_id'], testUserId);
    });

    test('sync() only pushes local fics modified since last sync', () async {
      // Set lastSyncAt to 1 hour ago
      final lastSyncTime = DateTime.now().subtract(const Duration(hours: 1));
      await prefs.setString('last_sync_at', lastSyncTime.toIso8601String());
      lastSyncAt.value = lastSyncTime;

      // Setup: Insert 3 local fics with different modification times
      await db.ficsDao.createFic(
        FicsCompanion.insert(
          title: 'Old Fic',
          author: 'Author',
          words: 50000,
          status: .ongoing,
          readStatus: .unread,
          tags: const Value(''),
          modifiedAt: Value(lastSyncTime.subtract(const Duration(minutes: 30))),
          addedAt: Value(DateTime(2024, 1, 15, 8, 0)),
        ),
      );

      await db.ficsDao.createFic(
        FicsCompanion.insert(
          title: 'New Fic 1',
          author: 'Author',
          words: 60000,
          status: .ongoing,
          readStatus: .reading,
          tags: const Value(''),
          modifiedAt: Value(DateTime.now()),
          addedAt: Value(DateTime(2024, 1, 15, 9, 0)),
        ),
      );

      await db.ficsDao.createFic(
        FicsCompanion.insert(
          title: 'New Fic 2',
          author: 'Author',
          words: 70000,
          status: .complete,
          readStatus: .finished,
          tags: const Value(''),
          modifiedAt: Value(DateTime.now()),
          addedAt: Value(DateTime(2024, 1, 15, 9, 0)),
        ),
      );

      // Run sync
      final syncedCount = await syncService.sync(testUserId);

      // Verify: Only 2 new fics synced
      expect(syncedCount, 2);

      // Verify: Only new fics in Supabase
      final remoteFics = await mockSupabase.from('fics').select();
      expect(remoteFics.length, 2);
      expect(remoteFics.any((f) => f['title'] == 'New Fic 1'), true);
      expect(remoteFics.any((f) => f['title'] == 'New Fic 2'), true);
      expect(remoteFics.any((f) => f['title'] == 'Old Fic'), false);
    });
  });

  group('SyncService - Concurrent Modifications', () {
    test('sync() handles concurrent modifications - push then pull', () async {
      final ficId = const Uuid().v4();

      // Setup: Same fic modified locally and remotely with different data
      await db.ficsDao.createFic(
        FicsCompanion.insert(
          id: Value(ficId),
          title: 'Local Title',
          author: 'Author',
          words: 50000,
          status: .ongoing,
          readStatus: .reading,
          tags: const Value(''),
          createdAt: Value(DateTime(2024, 1, 10)),
          modifiedAt: Value(DateTime(2024, 1, 15, 10, 30)),
          addedAt: Value(DateTime(2024, 1, 10)),
        ),
      );

      final remoteFic = {
        'id': ficId,
        'user_id': testUserId,
        'title': 'Remote Title',
        'author': 'Author',
        'words': 60000,
        'status': 'complete',
        'read_status': 'finished',
        'tags': '[]',
        'created_at': DateTime(2024, 1, 10).toIso8601String(),
        'updated_at': DateTime(2024, 1, 10).toIso8601String(),
        'added_at': DateTime(2024, 1, 10).toIso8601String(),
        'modified_at': DateTime(2024, 1, 15, 10, 0).toIso8601String(),
        'is_deleted': false,
      };

      await mockSupabase.from('fics').insert(remoteFic);

      // Run sync (pushes local to remote, then pulls remote to local)
      final syncedCount = await syncService.sync(testUserId);

      // Verify: 1 fic synced
      expect(syncedCount, 1);

      // Verify: After sync, local has remote data (pull overwrites)
      final localFics = await db.ficsDao.select(db.ficsDao.fics).get();
      expect(localFics.length, 1);
      expect(localFics[0].title, 'Remote Title');
      expect(localFics[0].words, 60000);

      // Verify: Remote also has local data (push happened before pull)
      final remoteFics = await mockSupabase.from('fics').select();
      expect(remoteFics.length, 1);
      expect(remoteFics[0]['title'], 'Local Title');
    });

    test('sync() handles no concurrent modifications - different fics', () async {
      // Setup: Different fics locally and remotely (no overlap)
      await db.ficsDao.createFic(
        FicsCompanion.insert(
          title: 'Local Fic',
          author: 'Author',
          words: 50000,
          status: .ongoing,
          readStatus: .reading,
          tags: const Value(''),
          modifiedAt: Value(DateTime(2024, 1, 15, 10, 0)),
          addedAt: Value(DateTime(2024, 1, 15, 9, 0)),
        ),
      );

      final remoteFic = {
        'id': const Uuid().v4(),
        'user_id': testUserId,
        'title': 'Remote Fic',
        'author': 'Author',
        'words': 60000,
        'status': 'complete',
        'read_status': 'finished',
        'tags': '[]',
        'created_at': DateTime(2024, 1, 10).toIso8601String(),
        'updated_at': DateTime(2024, 1, 10).toIso8601String(),
        'added_at': DateTime(2024, 1, 10).toIso8601String(),
        'modified_at': DateTime(2024, 1, 15, 11, 0).toIso8601String(),
        'is_deleted': false,
      };

      await mockSupabase.from('fics').insert(remoteFic);

      // Run sync
      final syncedCount = await syncService.sync(testUserId);

      // Verify: 2 unique fics synced
      expect(syncedCount, 2);

      // Verify: Both fics exist locally
      final localFics = await db.ficsDao.select(db.ficsDao.fics).get();
      expect(localFics.length, 2);
      expect(localFics.any((f) => f.title == 'Local Fic'), true);
      expect(localFics.any((f) => f.title == 'Remote Fic'), true);

      // Verify: Both fics exist remotely
      final remoteFics = await mockSupabase.from('fics').select();
      expect(remoteFics.length, 2);
      expect(remoteFics.any((f) => f['title'] == 'Local Fic'), true);
      expect(remoteFics.any((f) => f['title'] == 'Remote Fic'), true);
    });
  });

  group('SyncService - Synced Count Calculation', () {
    test('sync() calculates correct count - unique fics only', () async {
      // Setup: 3 local fics, 2 remote fics, 1 overlap
      await db.ficsDao.createFic(createTestFic(title: 'Local 1'));
      await db.ficsDao.createFic(createTestFic(title: 'Local 2'));

      final sharedFic = await db.ficsDao.createFic(createTestFic(title: 'Shared'));

      final remoteFic1 = {
        'id': const Uuid().v4(),
        'user_id': testUserId,
        'title': 'Remote 1',
        'author': 'Author',
        'words': 50000,
        'status': 'ongoing',
        'read_status': 'reading',
        'tags': '[]',
        'created_at': DateTime(2024, 1, 10).toIso8601String(),
        'updated_at': DateTime(2024, 1, 10).toIso8601String(),
        'added_at': DateTime(2024, 1, 10).toIso8601String(),
        'modified_at': DateTime(2024, 1, 15, 10, 0).toIso8601String(),
        'is_deleted': false,
      };

      final remoteFic2 = {
        'id': const Uuid().v4(),
        'user_id': testUserId,
        'title': 'Remote 2',
        'author': 'Author',
        'words': 60000,
        'status': 'complete',
        'read_status': 'completed',
        'tags': '[]',
        'created_at': DateTime(2024, 1, 11).toIso8601String(),
        'updated_at': DateTime(2024, 1, 11).toIso8601String(),
        'added_at': DateTime(2024, 1, 11).toIso8601String(),
        'modified_at': DateTime(2024, 1, 15, 11, 0).toIso8601String(),
        'is_deleted': false,
      };

      final remoteShared = {
        'id': sharedFic.id,
        'user_id': testUserId,
        'title': 'Shared',
        'author': 'Author',
        'words': 70000,
        'status': 'ongoing',
        'read_status': 'reading',
        'tags': '[]',
        'created_at': DateTime(2024, 1, 12).toIso8601String(),
        'updated_at': DateTime(2024, 1, 12).toIso8601String(),
        'added_at': DateTime(2024, 1, 12).toIso8601String(),
        'modified_at': DateTime(2024, 1, 15, 12, 0).toIso8601String(),
        'is_deleted': false,
      };

      await mockSupabase.from('fics').insert([remoteFic1, remoteFic2, remoteShared]);

      // Run sync
      final syncedCount = await syncService.sync(testUserId);

      // Verify: Union of unique IDs = 5
      // Local: Local 1, Local 2, Shared
      // Remote: Remote 1, Remote 2, Shared
      // Union: Local 1, Local 2, Shared, Remote 1, Remote 2 = 5
      expect(syncedCount, 5);
    });
  });

  group('SyncService - Bidirectional Sync', () {
    test('sync() pulls and pushes in both directions', () async {
      // Setup: Local and remote fics (no overlap)
      await db.ficsDao.createFic(createTestFic(title: 'Local 1'));
      await db.ficsDao.createFic(createTestFic(title: 'Local 2'));

      final remoteFic1 = {
        'id': const Uuid().v4(),
        'user_id': testUserId,
        'title': 'Remote 1',
        'author': 'Author',
        'words': 50000,
        'status': 'ongoing',
        'read_status': 'reading',
        'tags': '[]',
        'created_at': DateTime(2024, 1, 10).toIso8601String(),
        'updated_at': DateTime(2024, 1, 10).toIso8601String(),
        'added_at': DateTime(2024, 1, 10).toIso8601String(),
        'modified_at': DateTime(2024, 1, 15, 10, 0).toIso8601String(),
        'is_deleted': false,
      };

      final remoteFic2 = {
        'id': const Uuid().v4(),
        'user_id': testUserId,
        'title': 'Remote 2',
        'author': 'Author',
        'words': 60000,
        'status': 'complete',
        'read_status': 'completed',
        'tags': '[]',
        'created_at': DateTime(2024, 1, 11).toIso8601String(),
        'updated_at': DateTime(2024, 1, 11).toIso8601String(),
        'added_at': DateTime(2024, 1, 11).toIso8601String(),
        'modified_at': DateTime(2024, 1, 15, 11, 0).toIso8601String(),
        'is_deleted': false,
      };

      await mockSupabase.from('fics').insert([remoteFic1, remoteFic2]);

      // Run sync
      final syncedCount = await syncService.sync(testUserId);

      // Verify: 4 unique fics synced
      expect(syncedCount, 4);

      // Verify: Local fics pushed to Supabase
      final remoteFics = await mockSupabase.from('fics').select();
      expect(remoteFics.length, 4);
      expect(remoteFics.any((f) => f['title'] == 'Local 1'), true);
      expect(remoteFics.any((f) => f['title'] == 'Local 2'), true);

      // Verify: Remote fics pulled locally
      final localFics = await db.ficsDao.select(db.ficsDao.fics).get();
      expect(localFics.length, 4);
      expect(localFics.any((f) => f.title == 'Remote 1'), true);
      expect(localFics.any((f) => f.title == 'Remote 2'), true);
    });
  });

  group('SyncService - Delete Operations', () {
    test('permanentlyDeleteFic deletes from both local and remote', () async {
      // Setup: Create a fic locally and remotely
      final localFic = await db.ficsDao.createFic(createTestFic(title: 'To Delete'));

      final remoteFic = {
        'id': localFic.id,
        'user_id': testUserId,
        'title': 'To Delete',
        'author': 'Author',
        'words': 50000,
        'status': 'ongoing',
        'read_status': 'reading',
        'tags': '[]',
        'created_at': DateTime(2024, 1, 10).toIso8601String(),
        'updated_at': DateTime(2024, 1, 10).toIso8601String(),
        'added_at': DateTime(2024, 1, 10).toIso8601String(),
        'modified_at': DateTime(2024, 1, 15, 10, 0).toIso8601String(),
        'is_deleted': false,
      };

      await mockSupabase.from('fics').insert(remoteFic);

      // Verify fic exists in both places
      final localFicsBefore = await db.ficsDao.select(db.ficsDao.fics).get();
      expect(localFicsBefore.length, 1);
      final remoteFicsBefore = await mockSupabase.from('fics').select();
      expect(remoteFicsBefore.length, 1);

      // Delete fic
      await syncService.permanentlyDeleteFic(localFic.id);

      // Verify: Deleted from local database
      final localFicsAfter = await db.ficsDao.select(db.ficsDao.fics).get();
      expect(localFicsAfter.length, 0);

      // Verify: Deleted from Supabase
      final remoteFicsAfter = await mockSupabase.from('fics').select();
      expect(remoteFicsAfter.length, 0);
    });

    test('permanentlyDeleteAllDeleted removes all soft-deleted fics', () async {
      // Setup: Create soft-deleted fics locally and remotely
      final deletedFic1 = await db.ficsDao.createFic(
        createTestFic(title: 'Deleted 1').copyWith(isDeleted: const Value(true)),
      );

      final deletedFic2 = await db.ficsDao.createFic(
        createTestFic(title: 'Deleted 2').copyWith(isDeleted: const Value(true)),
      );

      final remoteDeleted1 = {
        'id': deletedFic1.id,
        'user_id': testUserId,
        'title': 'Deleted 1',
        'author': 'Author',
        'words': 50000,
        'status': 'ongoing',
        'read_status': 'reading',
        'tags': '[]',
        'created_at': DateTime(2024, 1, 10).toIso8601String(),
        'updated_at': DateTime(2024, 1, 10).toIso8601String(),
        'added_at': DateTime(2024, 1, 10).toIso8601String(),
        'modified_at': DateTime(2024, 1, 15, 10, 0).toIso8601String(),
        'is_deleted': true,
      };

      final remoteDeleted2 = {
        'id': deletedFic2.id,
        'user_id': testUserId,
        'title': 'Deleted 2',
        'author': 'Author',
        'words': 60000,
        'status': 'complete',
        'read_status': 'completed',
        'tags': '[]',
        'created_at': DateTime(2024, 1, 11).toIso8601String(),
        'updated_at': DateTime(2024, 1, 11).toIso8601String(),
        'added_at': DateTime(2024, 1, 11).toIso8601String(),
        'modified_at': DateTime(2024, 1, 15, 11, 0).toIso8601String(),
        'is_deleted': true,
      };

      await mockSupabase.from('fics').insert([remoteDeleted1, remoteDeleted2]);

      // Verify deleted fics exist
      final localFicsBefore = await db.ficsDao.select(db.ficsDao.fics).get();
      expect(localFicsBefore.length, 2);
      final remoteFicsBefore = await mockSupabase.from('fics').select();
      expect(remoteFicsBefore.length, 2);

      // Delete all soft-deleted fics
      await syncService.permanentlyDeleteAllDeleted();

      // Verify: All deleted from local database
      final localFicsAfter = await db.ficsDao.select(db.ficsDao.fics).get();
      expect(localFicsAfter.length, 0);

      // Verify: All deleted from Supabase
      final remoteFicsAfter = await mockSupabase.from('fics').select();
      expect(remoteFicsAfter.length, 0);
    });
  });

  group('SyncService - State Management', () {
    test('sync() sets isSyncing correctly', () async {
      // Setup: Empty sync
      expect(isSyncing.value, false);

      // Start sync (don't await)
      final syncFuture = syncService.sync(testUserId);

      // isSyncing should be true during sync
      expect(isSyncing.value, true);

      // Wait for sync to complete
      await syncFuture;

      // isSyncing should be false after sync
      expect(isSyncing.value, false);
    });

    test('sync() updates lastSyncAt after successful sync', () async {
      final beforeSync = DateTime.now();

      // Run empty sync
      await syncService.sync(testUserId);

      // Verify: lastSyncAt updated
      expect(lastSyncAt.value, isNotNull);
      expect(lastSyncAt.value!.isAfter(beforeSync), true);
    });

    test('sync() persists lastSyncAt to SharedPreferences', () async {
      // Run empty sync
      await syncService.sync(testUserId);
      // Verify: lastSyncAt persisted
      final savedTime = prefs.getString('last_sync_at');
      expect(savedTime, isNotNull);

      final parsedTime = DateTime.parse(savedTime!);
      expect(parsedTime, lastSyncAt.value);
    });

    test('clearSyncState resets lastSyncAt', () async {
      // Set a lastSyncAt value
      final testTime = DateTime(2024, 1, 15, 10, 0);
      await prefs.setString('last_sync_at', testTime.toIso8601String());
      lastSyncAt.value = testTime;

      expect(lastSyncAt.value, testTime);

      // Clear sync state
      await syncService.clearSyncState();

      // Verify: lastSyncAt reset to null
      expect(lastSyncAt.value, null);
    });

    test('clearSyncState triggers refresh', () async {
      final initialTrigger = refreshTrigger.value;

      await syncService.clearSyncState();

      // Wait for debounce (500ms + small buffer)
      await Future.delayed(const Duration(milliseconds: 600));

      // Verify: refresh triggered
      expect(refreshTrigger.value, greaterThan(initialTrigger));
    });
  });

  group('SyncService - Empty Sync', () {
    test('sync() returns 0 when no fics to sync', () async {
      // Setup: Empty local and remote
      final localFics = await db.ficsDao.select(db.ficsDao.fics).get();
      expect(localFics.length, 0);
      final remoteFics = await mockSupabase.from('fics').select();
      expect(remoteFics.length, 0);

      // Run sync
      final syncedCount = await syncService.sync(testUserId);

      // Verify: 0 fics synced
      expect(syncedCount, 0);

      // Verify: lastSyncAt still updated
      expect(lastSyncAt.value, isNotNull);
    });
  });

  group('SyncService - Refresh Trigger', () {
    test('triggerRefresh increments refreshTrigger after debounce', () async {
      final initialTrigger = refreshTrigger.value;

      triggerRefresh();
      triggerRefresh();
      triggerRefresh();

      // Wait for debounce (500ms + small buffer)
      await Future.delayed(const Duration(milliseconds: 600));

      // Should only increment once (debounced)
      expect(refreshTrigger.value, initialTrigger + 1);
    });
  });
}
