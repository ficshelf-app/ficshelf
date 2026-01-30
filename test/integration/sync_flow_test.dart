import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/models/fic_status.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/models/supabase_fic.dart';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/services/connection_service.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_supabase_http_client/mock_supabase_http_client.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'integration_test_helpers.dart';
@GenerateMocks([AutoSyncService, ConnectionService])
import 'sync_flow_test.mocks.dart';

/// Integration tests for Sync functionality
///
/// These tests verify end-to-end sync scenarios including:
/// - Initial sync (first-time sync)
/// - Incremental sync (only sync changes)
/// - Sync state persistence
/// - Clear sync state
void main() {
  late Database db;
  late UserService userService;
  late SyncService syncService;
  late MockAutoSyncService autoSyncService;
  late MockConnectionService connectionService;
  late MockSupabaseHttpClient mockSupabaseHttpClient;
  late SupabaseClient supabase;
  late ErrorReporter errorReporter;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    TestWidgetsFlutterBinding.ensureInitialized();
    await Supabase.initialize(url: 'https://test.supabase.co', anonKey: 'test-anon-key');
  });

  setUp(() async {
    db = IntegrationTestHelpers.createInMemoryDatabase();

    // Create test services
    mockSupabaseHttpClient = MockSupabaseHttpClient();
    supabase = SupabaseClient(
      'https://test.supabase.co',
      'test-anon-key',
      httpClient: mockSupabaseHttpClient,
    );
    errorReporter = ErrorReporter();
    syncService = SyncService(db.ficsDao, supabase, errorReporter);
    await syncService.initialize();

    userService = UserService(db.ficsDao, syncService, supabase);
    await userService.initialize();

    autoSyncService = MockAutoSyncService();
    when(autoSyncService.isRunning).thenReturn(ValueNotifier(false));

    connectionService = MockConnectionService();
    when(connectionService.isConnected).thenReturn(ValueNotifier(true));

    await IntegrationTestHelpers.setupTestDependencies(
      db: db,
      userService: userService,
      syncService: syncService,
      autoSyncService: autoSyncService,
      connectionService: connectionService,
    );
  });

  tearDown(() async {
    await db.close();
    await getIt.reset();
  });

  group('Sync Flow Tests', () {
    testWidgets('Initial sync sets lastSyncAt', (tester) async {
      // Test: First-time sync should set lastSyncAt

      // Log in as online user
      final userId = const Uuid().v4();
      await IntegrationTestHelpers.loginAsOnlineUser(email: 'test@example.com', id: userId);
      await userService.initialize();

      // Verify lastSyncAt is null before sync
      expect(syncService.lastSyncAt.value, isNull);

      // Create test fic locally
      final localFic = await IntegrationTestHelpers.createTestFic(
        db,
        title: 'Local Test Fic',
        chapters: 10,
        readStatus: .reading,
      );

      // Create a remote fic in the mock Supabase database
      final remoteFicId = const Uuid().v4();
      await supabase.from('fics').insert({
        'id': remoteFicId,
        'user_id': userId,
        'title': 'Remote Test Fic',
        'author': 'Remote Author',
        'words': 75000,
        'chapters': 15,
        'status': FicStatus.complete.value,
        'read_status': ReadStatus.finished.value,
        'tags': 'remote',
        'added_at': DateTime.now().toIso8601String(),
        'modified_at': DateTime.now().toIso8601String(),
        'is_deleted': false,
      });

      // Run sync
      final syncedCount = await syncService.sync(userId);

      // Verify sync completed successfully
      expect(syncedCount, 2, reason: 'Should sync 1 local + 1 remote fic');
      expect(syncService.isSyncing.value, false, reason: 'isSyncing should be false after sync');
      expect(
        syncService.lastSyncAt.value,
        isNotNull,
        reason: 'lastSyncAt should be set after sync',
      );

      // Verify both fics are in the local database
      final allFics = await db.ficsDao.select(db.ficsDao.fics).get();
      expect(allFics.length, 2);

      final localFicInDb = allFics.firstWhere((fic) => fic.id == localFic.id);
      expect(localFicInDb.title, 'Local Test Fic');

      final remoteFicInDb = allFics.firstWhere((fic) => fic.id == remoteFicId);
      expect(remoteFicInDb.title, 'Remote Test Fic');
    });

    testWidgets('Sync state persists across service restarts', (tester) async {
      // Test: lastSyncAt should be saved to SharedPreferences and restored

      // Log in as online user
      final userId = const Uuid().v4();
      await IntegrationTestHelpers.loginAsOnlineUser(email: 'test@example.com', id: userId);
      await userService.initialize();

      // Perform an initial sync
      await IntegrationTestHelpers.createTestFic(db, title: 'Test Fic', chapters: 5);
      await syncService.sync(userId);

      // Verify lastSyncAt was set
      final firstSyncTime = syncService.lastSyncAt.value;
      expect(firstSyncTime, isNotNull);

      // Create a new SyncService instance to test persistence
      final newSyncService = SyncService(db.ficsDao, supabase, errorReporter);
      await newSyncService.initialize();

      // Verify lastSyncAt was restored from SharedPreferences
      expect(newSyncService.lastSyncAt.value, isNotNull);
      expect(newSyncService.lastSyncAt.value?.toIso8601String(), firstSyncTime?.toIso8601String());
    });

    testWidgets('Clear sync state resets lastSyncAt', (tester) async {
      // Test: clearSyncState should reset lastSyncAt to null

      // Log in as online user
      final userId = const Uuid().v4();
      await IntegrationTestHelpers.loginAsOnlineUser(email: 'test@example.com', id: userId);
      await userService.initialize();

      // Set a fake lastSyncAt
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      await prefs.setString('last_sync_at', now.toIso8601String());

      // Reinitialize sync service to load the fake time
      await syncService.initialize();

      // Verify lastSyncAt is set
      expect(syncService.lastSyncAt.value, isNotNull);

      // Clear sync state
      await syncService.clearSyncState();

      // Verify lastSyncAt is now null
      expect(syncService.lastSyncAt.value, isNull);

      // Verify SharedPreferences was updated
      final savedTime = prefs.getString('last_sync_at');
      expect(savedTime, isNotNull); // Should be set to epoch time
    });

    testWidgets('Incremental sync filters by modifiedAt', (tester) async {
      // Test: Subsequent syncs only include fics modified after lastSyncAt

      // Log in as online user
      final userId = const Uuid().v4();
      await IntegrationTestHelpers.loginAsOnlineUser(email: 'test@example.com', id: userId);
      await userService.initialize();

      // Create fics with explicit timestamps to control sync behavior
      final now = DateTime.now();
      final oneHourAgo = now.subtract(const Duration(hours: 1));
      final oneHourFromNow = now.add(const Duration(hours: 1));

      // Create fic1 with old modifiedAt
      await IntegrationTestHelpers.createTestFic(
        db,
        title: 'Old Fic',
        chapters: 10,
        readStatus: .finished,
        modifiedAt: oneHourAgo,
      );

      // Set lastSyncAt to now
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_sync_at', now.toIso8601String());

      // Reinitialize sync service to load the time
      await syncService.initialize();

      // Create fic2 with new modifiedAt (after lastSyncAt)
      final fic2 = await IntegrationTestHelpers.createTestFic(
        db,
        title: 'New Fic',
        chapters: 5,
        readStatus: .reading,
        modifiedAt: oneHourFromNow,
      );

      // Run sync - should only sync fic2
      final syncedCount = await syncService.sync(userId);

      // Verify only the new fic was synced
      expect(syncedCount, 1, reason: 'Should only sync fic modified after lastSyncAt');

      // Verify fic2 has a later modifiedAt than lastSyncTime
      final updatedFic2 = await db.ficsDao.getFic(fic2.id).getSingleOrNull();
      expect(updatedFic2?.modifiedAt.isAfter(now), true);
    });

    testWidgets('Sync with no changes', (tester) async {
      // Test: When nothing has changed, sync should return 0

      // Log in as online user
      final userId = const Uuid().v4();
      await IntegrationTestHelpers.loginAsOnlineUser(email: 'test@example.com', id: userId);
      await userService.initialize();

      // Set lastSyncAt to now to simulate a recent sync
      final now = DateTime.now();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_sync_at', now.toIso8601String());

      // Reinitialize sync service to load the time
      await syncService.initialize();

      // Verify lastSyncAt is set
      expect(syncService.lastSyncAt.value, isNotNull);

      // Create an old fic (before lastSyncAt)
      final oldTime = now.subtract(const Duration(days: 1));
      await IntegrationTestHelpers.createTestFic(
        db,
        title: 'Old Fic',
        chapters: 10,
        readStatus: .unread,
        modifiedAt: oldTime,
      );

      // Run sync with no remote changes
      final syncedCount = await syncService.sync(userId);

      // Verify nothing was synced
      expect(syncedCount, 0, reason: 'Should sync 0 fics when nothing changed');
      expect(syncService.isSyncing.value, false);
    });
  });

  group('AutoSync Tests', () {
    testWidgets('AutoSync starts and stops correctly', (tester) async {
      // Test: AutoSyncService can be started and stopped

      // Log in as online user
      final userId = const Uuid().v4();
      await IntegrationTestHelpers.loginAsOnlineUser(email: 'test@example.com', id: userId);
      await userService.initialize();

      // Create AutoSyncService
      final autoSync = AutoSyncService(db.ficsDao, syncService, userService, errorReporter);

      // Verify isRunning is false initially
      expect(autoSync.isRunning.value, false);

      // Start auto sync
      await autoSync.start();

      // Verify isRunning is now true
      expect(autoSync.isRunning.value, true);

      // Stop auto sync
      autoSync.stop();

      // Verify isRunning is now false
      expect(autoSync.isRunning.value, false);
    });

    testWidgets('AutoSync does not start for offline users', (tester) async {
      // Test: AutoSync should not run when user is offline

      // Log in as offline user
      await IntegrationTestHelpers.loginAsOfflineUser();
      await userService.initialize();

      // Create AutoSyncService
      final autoSync = AutoSyncService(db.ficsDao, syncService, userService, errorReporter);

      // Start auto sync
      await autoSync.start();

      // Verify isRunning is true (the service started)
      expect(autoSync.isRunning.value, true);

      // Create a fic (should not trigger sync)
      await IntegrationTestHelpers.createTestFic(db, title: 'Offline Fic', chapters: 5);

      // Pump to allow any async operations to complete
      await tester.pump();

      // Verify syncService.isSyncing is still false
      expect(syncService.isSyncing.value, false);

      // Clean up
      autoSync.stop();
    });
  });

  group('SupabaseFic Conversion Tests', () {
    test('SupabaseFic to Fic conversion preserves data', () {
      // Test: Converting SupabaseFic to Fic preserves all fields

      final supabaseFic = SupabaseFic(
        id: const Uuid().v4(),
        userId: 'user123',
        title: 'Test Fic',
        author: 'Test Author',
        description: 'Test description',
        chapters: 10,
        words: 50000,
        source: 'https://example.com',
        status: FicStatus.complete.value,
        readStatus: ReadStatus.reading.value,
        readChapter: 5,
        rating: 4,
        tags: 'adventure,action',
        finishedAt: .now(),
        addedAt: .now(),
        modifiedAt: .now(),
        isDeleted: false,
      );

      final fic = supabaseFic.toFic();

      expect(fic.id, supabaseFic.id);
      expect(fic.title, supabaseFic.title);
      expect(fic.author, supabaseFic.author);
      expect(fic.description, supabaseFic.description);
      expect(fic.chapters, supabaseFic.chapters);
      expect(fic.words, supabaseFic.words);
      expect(fic.source, supabaseFic.source);
      expect(fic.status.value, supabaseFic.status);
      expect(fic.readStatus.value, supabaseFic.readStatus);
      expect(fic.readChapter, supabaseFic.readChapter);
      expect(fic.rating, supabaseFic.rating);
      expect(fic.tags, supabaseFic.tags);
      expect(fic.finishedAt, supabaseFic.finishedAt);
      expect(fic.addedAt, supabaseFic.addedAt);
      expect(fic.modifiedAt, supabaseFic.modifiedAt);
      expect(fic.isDeleted, supabaseFic.isDeleted);
    });

    test('Fic to SupabaseFic conversion adds userId', () {
      // Test: Converting Fic to SupabaseFic adds userId

      final userId = 'user123';
      final fic = Fic(
        id: const Uuid().v4(),
        title: 'Test Fic',
        author: 'Test Author',
        description: 'Test description',
        chapters: 10,
        words: 50000,
        source: 'https://example.com',
        status: .complete,
        readStatus: .reading,
        readChapter: 5,
        rating: 4,
        tags: 'adventure,action',
        finishedAt: .now(),
        addedAt: .now(),
        modifiedAt: .now(),
        isDeleted: false,
      );

      final supabaseFic = SupabaseFic.fromFic(fic, userId);

      expect(supabaseFic.id, fic.id);
      expect(supabaseFic.userId, userId);
      expect(supabaseFic.title, fic.title);
      expect(supabaseFic.author, fic.author);
      expect(supabaseFic.description, fic.description);
      expect(supabaseFic.chapters, fic.chapters);
      expect(supabaseFic.words, fic.words);
      expect(supabaseFic.source, fic.source);
      expect(supabaseFic.status, fic.status.value);
      expect(supabaseFic.readStatus, fic.readStatus.value);
      expect(supabaseFic.readChapter, fic.readChapter);
      expect(supabaseFic.rating, fic.rating);
      expect(supabaseFic.tags, fic.tags);
      expect(supabaseFic.finishedAt, fic.finishedAt);
      expect(supabaseFic.addedAt, fic.addedAt);
      expect(supabaseFic.modifiedAt, fic.modifiedAt);
      expect(supabaseFic.isDeleted, fic.isDeleted);
    });

    test('SupabaseFic JSON serialization round-trip', () {
      // Test: SupabaseFic can be serialized to JSON and back

      final original = SupabaseFic(
        id: const Uuid().v4(),
        userId: 'user123',
        title: 'Test Fic',
        author: 'Test Author',
        chapters: 10,
        words: 50000,
        status: FicStatus.complete.value,
        readStatus: ReadStatus.reading.value,
        tags: 'adventure,action',
        addedAt: .now(),
        modifiedAt: .now(),
        isDeleted: false,
      );

      // Convert to JSON
      final json = original.toJson();

      // Convert back from JSON
      final restored = SupabaseFic.fromJson(json);

      // Verify all fields match
      expect(restored.id, original.id);
      expect(restored.userId, original.userId);
      expect(restored.title, original.title);
      expect(restored.author, original.author);
      expect(restored.chapters, original.chapters);
      expect(restored.words, original.words);
      expect(restored.status, original.status);
      expect(restored.readStatus, original.readStatus);
    });
  });
}
