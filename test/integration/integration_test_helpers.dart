import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/main.dart';
import 'package:ficshelf/models/fic_status.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/router.dart';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/services/connection_service.dart';
import 'package:ficshelf/services/fichub_service.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:ficshelf/utils/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

typedef Auth = GoTrueClient;

/// Helper class for integration tests
///
/// Provides utility methods for setting up test environments,
/// creating test data, and common test operations.
class IntegrationTestHelpers {
  /// Creates an in-memory database for testing
  static Database createInMemoryDatabase() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    return Database(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
  }

  /// Sets up test dependencies
  ///
  /// This must be called before any tests to ensure proper initialization
  ///
  /// Note: SharedPreferences.setMockInitialValues and Supabase.initialize
  /// should be called in setUpAll() before calling this method
  static Future<void> setupTestDependencies({
    required Database db,
    UserService? userService,
    SyncService? syncService,
    AutoSyncService? autoSyncService,
    ConnectionService? connectionService,
    FicHubService? ficHubService,
  }) async {
    // Always reset getIt at the start to ensure clean state between tests
    // This is safe even if getIt has never been initialized
    try {
      await getIt.reset();
    } catch (_) {
      // Ignore errors if getIt wasn't initialized yet
    }

    // Disable shimmer animations in tests to prevent timer issues
    CustomShimmer.disableShimmer = true;

    TestWidgetsFlutterBinding.ensureInitialized();

    // Get SharedPreferences (should already be initialized with mock values)
    final prefs = await SharedPreferences.getInstance();

    // Register core test dependencies
    getIt.registerSingleton<Database>(db);
    getIt.registerSingleton<FicsDao>(db.ficsDao);
    getIt.registerSingleton<SharedPreferences>(prefs);

    // Register test Settings (without biometrics support)
    final settings = TestSettings();
    await settings.initialize();
    getIt.registerSingleton<Settings>(settings);

    // Register ErrorReporter
    getIt.registerSingleton<ErrorReporter>(ErrorReporter());

    // Register Supabase client and Auth (GoTrueClient)
    if (!getIt.isRegistered<SupabaseClient>()) {
      getIt.registerFactory<SupabaseClient>(() => Supabase.instance.client);
    }
    if (!getIt.isRegistered<Auth>()) {
      getIt.registerFactory<Auth>(() => Supabase.instance.client.auth);
    }

    // Register services if provided
    if (userService != null) {
      getIt.registerSingleton<UserService>(userService);
    }
    if (syncService != null) {
      getIt.registerSingleton<SyncService>(syncService);
    }
    if (autoSyncService != null) {
      getIt.registerSingleton<AutoSyncService>(autoSyncService);
    }
    if (connectionService != null) {
      getIt.registerSingleton<ConnectionService>(connectionService);
    }
    if (ficHubService != null) {
      getIt.registerSingleton<FicHubService>(ficHubService);
    }
  }

  /// Creates a test app widget with mocked dependencies
  ///
  /// Optionally resets the router to the initial location to prevent
  /// navigation state from leaking between tests.
  static Widget createTestApp({bool resetRouter = true}) {
    if (resetRouter) {
      // Reset router to initial location to prevent test isolation issues
      try {
        router.go('/');
      } catch (_) {
        // Router might not be initialized yet, ignore error
      }
    }
    return const FicShelfApp();
  }

  /// Pumps a widget and waits for animations
  ///
  /// Uses a limited number of pumps instead of pumpAndSettle to avoid timeouts
  /// when there are continuous rebuilds from infinite streams.
  static Future<void> pumpAndSettle(WidgetTester tester, Widget widget) async {
    // First, pump the widget
    await tester.pumpWidget(widget);

    // Pump a limited number of times to allow animations to complete
    // This prevents hanging when there are continuous rebuilds from infinite streams
    const maxPumps = 20;
    for (int i = 0; i < maxPumps; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Logs in as an offline user for testing
  static Future<void> loginAsOfflineUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_type', 'offline');
    await prefs.setString('user_id', 'offline-test-user');
    await prefs.setString('user_email', 'offline@ficshelf.test');
    await prefs.setString('user_name', 'Offline User');
  }

  /// Logs in as an online user for testing
  static Future<void> loginAsOnlineUser({required String email, required String id}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_type', 'online');
    await prefs.setString('user_id', id);
    await prefs.setString('user_email', email);
    await prefs.setString('user_created_at', DateTime.now().toIso8601String());
  }

  /// Clears all test data from SharedPreferences
  static Future<void> clearTestData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  /// Finds a widget by its key string
  static Finder findByKey(String key) {
    return find.byKey(ValueKey(key));
  }

  /// Finds a widget by its text content
  static Finder findByText(String text) {
    return find.text(text);
  }

  /// Finds a widget by its widget type
  static Finder findByType<T extends Widget>() {
    return find.byType(T);
  }

  /// Enters text into a text field
  static Future<void> enterText(WidgetTester tester, Finder finder, String text) async {
    await tester.enterText(finder, text);
    await tester.pumpAndSettle();
  }

  /// Taps a widget and waits for animations
  ///
  /// Uses a limited number of pumps instead of pumpAndSettle to avoid timeouts
  /// when there are continuous rebuilds from database streams (e.g., during deleteAllFics).
  static Future<void> tap(
    WidgetTester tester,
    Finder finder, {
    Duration duration = const Duration(milliseconds: 500),
  }) async {
    await tester.tap(finder);

    // Pump a limited number of times to allow animations to complete
    // This prevents hanging when there are continuous rebuilds from infinite streams
    const maxPumps = 20;
    for (int i = 0; i < maxPumps; i++) {
      await tester.pump(duration);
    }
  }

  /// Scrolls until a widget is visible
  static Future<void> scrollUntilVisible(
    WidgetTester tester,
    Finder scrollable,
    Finder target, {
    double delta = 100.0,
    int maxScrolls = 50,
  }) async {
    await tester.scrollUntilVisible(target, 100.0, scrollable: scrollable);
    await tester.pumpAndSettle();
  }

  /// Waits for a finder to find at least one widget
  static Future<void> waitForFinder(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final end = tester.binding.clock.now().add(timeout);
    while (finder.evaluate().isEmpty && tester.binding.clock.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (finder.evaluate().isEmpty) {
      throw TestFailure('Timeout waiting for finder: $finder');
    }
  }

  /// Creates test fic data in the database
  static Future<Fic> createTestFic(
    Database db, {
    String? id,
    required String title,
    String? author,
    int? chapters,
    int? words,
    String? source,
    ReadStatus readStatus = .unread,
    FicStatus status = .complete,
    DateTime? modifiedAt,
  }) async {
    final fic = FicsCompanion(
      id: id != null ? Value(id) : Value(const Uuid().v4()),
      title: Value(title),
      author: Value(author ?? 'Test Author'),
      chapters: chapters != null ? Value(chapters) : const Value.absent(),
      words: Value(words ?? 50000),
      source: source != null ? Value(source) : const Value.absent(),
      status: Value(status),
      readStatus: Value(readStatus),
      addedAt: Value(DateTime.now()),
      modifiedAt: Value(modifiedAt ?? .now()),
    );

    return await db.ficsDao.createFic(fic);
  }

  /// Creates multiple test fics in the database
  static Future<List<Fic>> createTestFics(
    Database db, {
    required int count,
    ReadStatus readStatus = .unread,
  }) async {
    final fics = <Fic>[];
    for (int i = 0; i < count; i++) {
      final fic = await createTestFic(
        db,
        title: 'Test Fic $i',
        author: 'Test Author $i',
        chapters: 10,
        words: 50000,
        readStatus: readStatus,
      );
      fics.add(fic);
    }
    return fics;
  }
}

/// Test-safe Settings class that doesn't require local_auth plugin
class TestSettings extends Settings {
  @override
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    // Skip biometrics check in tests - biometrics not available in test environment
    biometricsEnabled.value = prefs.getBool('biometricsEnabled') ?? false;
    biometricsAvailable.value = false; // Disable biometrics in tests
  }
}
