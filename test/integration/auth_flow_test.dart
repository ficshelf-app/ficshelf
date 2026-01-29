import 'package:ficshelf/components/display/custom_shimmer.dart';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/services/connection_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/models/app_user.dart';
import 'package:ficshelf/screens/dashboard/dashboard_screen.dart';
import 'package:ficshelf/screens/settings_screen.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'integration_test_helpers.dart';

@GenerateMocks([AutoSyncService, ConnectionService])
import 'auth_flow_test.mocks.dart';

/// Integration tests for Authentication & Onboarding flows
///
/// These tests verify end-to-end user authentication scenarios including:
/// - Offline account creation
/// - Login screen navigation
/// - User session persistence
/// - Logout flow
void main() {
  // setUpAll is called once before all tests
  setUpAll(() async {
    // Initialize SharedPreferences mock BEFORE any other initialization
    // This must be called before Supabase.initialize() or any service that uses SharedPreferences
    SharedPreferences.setMockInitialValues({});
    TestWidgetsFlutterBinding.ensureInitialized();

    // Initialize Supabase with test credentials
    // Note: This will trigger an HttpClient warning, which is expected in widget tests
    // The actual HTTP calls are mocked/handled by our test setup
    await Supabase.initialize(url: 'https://test.supabase.co', anonKey: 'test-anon-key');
  });

  late Database db;
  late UserService userService;
  late SyncService syncService;
  late MockAutoSyncService autoSyncService;
  late MockConnectionService connectionService;

  group('Authentication Flow Tests', () {
    setUp(() async {
      // Initialize test environment
      db = IntegrationTestHelpers.createInMemoryDatabase();

      // Create sync service with ErrorReporter
      final supabase = SupabaseClient('https://test.supabase.co', 'test-anon-key');
      final errorReporter = ErrorReporter();
      syncService = SyncService(db.ficsDao, supabase, errorReporter);
      await syncService.initialize();

      // Create user service with required dependencies
      userService = UserService(db.ficsDao, syncService, supabase);
      await userService.initialize();

      autoSyncService = MockAutoSyncService();
      when(autoSyncService.isRunning).thenReturn(ValueNotifier(true));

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
      await IntegrationTestHelpers.clearTestData();
      await db.close();
      await getIt.reset();
      // Reset shimmer flag for next test
      CustomShimmer.disableShimmer = false;
    });

    testWidgets('1.3 Offline Account Creation', (tester) async {
      // Test: User creates an offline account by tapping "Use Offline"

      // Start at login screen (default route when not logged in)
      await IntegrationTestHelpers.pumpAndSettle(tester, IntegrationTestHelpers.createTestApp());

      // Verify we're on the login screen
      expect(find.text('Welcome Back'), findsOneWidget);
      expect(find.text('Sign in to continue your reading journey'), findsOneWidget);

      // Tap the "Use Offline Account" button
      await IntegrationTestHelpers.tap(tester, find.text('Use Offline Account'));

      // Wait for navigation to complete
      await tester.pumpAndSettle();

      // Verify user is logged in as offline
      expect(userService.isLoggedIn.value, true);
      expect(userService.isOnline.value, false);
      expect(userService.currentUser.value?.email, 'offline@ficshelf.local');

      // Verify we're on the dashboard screen
      expect(find.byType(DashboardScreen), findsOneWidget);
    });

    testWidgets('1.5 Logout Flow', (tester) async {
      // Test: User logs out from settings

      // First, log in as offline user
      await IntegrationTestHelpers.loginAsOfflineUser();
      await userService.initialize();

      await IntegrationTestHelpers.pumpAndSettle(tester, IntegrationTestHelpers.createTestApp());

      // Verify we're logged in and on dashboard
      expect(userService.isLoggedIn.value, true);
      expect(find.byType(DashboardScreen), findsOneWidget);

      // Create a test fic to verify it gets deleted on logout
      await IntegrationTestHelpers.createTestFics(db, count: 3, readStatus: .reading);

      var ficCount = await db.ficsDao.getFicCount().getSingleOrNull();
      expect(ficCount, 3);

      // Navigate to settings
      // The settings button should be in the bottom navigation
      await IntegrationTestHelpers.tap(tester, find.text('Settings'));

      await tester.pumpAndSettle();

      // Verify we're on settings screen
      expect(find.byType(SettingsScreen), findsOneWidget);

      // Scroll to find logout button
      await tester.scrollUntilVisible(find.text('Log Out'), 100.0);

      // Tap logout button
      await tester.tap(find.text('Log Out'));

      // Wait for the confirmation dialog to appear
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      // Offline users get a confirmation dialog - tap "Delete Everything" to confirm
      await tester.tap(find.text('Delete Everything'));

      // Wait for logout to complete and navigation to happen
      // The logout screen performs async operations before navigating
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      // Verify user is logged out
      expect(userService.isLoggedIn.value, false);
      expect(userService.currentUser.value, isNull);

      // Verify all fics were deleted
      ficCount = await db.ficsDao.getFicCount().getSingleOrNull();
      expect(ficCount, 0);

      // Verify we're back on login screen
      expect(find.text('Welcome Back'), findsOneWidget);
    });

    testWidgets('Offline user persists across app restarts', (tester) async {
      // Test: User session is persisted and restored

      // First, log in as offline user
      await IntegrationTestHelpers.loginAsOfflineUser();
      await userService.initialize();

      await IntegrationTestHelpers.pumpAndSettle(tester, IntegrationTestHelpers.createTestApp());

      // Verify user is logged in
      expect(userService.isLoggedIn.value, true);
      expect(userService.currentUser.value?.isOffline, true);

      // Verify SharedPreferences contains user data
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('user_type'), 'offline');
      expect(prefs.getString('user_id'), isNotNull);
      expect(prefs.getString('user_email'), isNotNull);
    });

    testWidgets('Offline account has correct default values', (tester) async {
      // Test: Offline account has expected default values

      await IntegrationTestHelpers.loginAsOfflineUser();
      await userService.initialize();

      await IntegrationTestHelpers.pumpAndSettle(tester, IntegrationTestHelpers.createTestApp());

      final user = userService.currentUser.value;
      expect(user, isNotNull);
      expect(user!.isOffline, true);
      expect(user.id, 'offline-user');
      expect(user.email, 'offline@ficshelf.local');
      expect(user.name, 'Offline User');
      expect(user.type, UserType.offline);
    });

    testWidgets('Multiple logout calls are safe', (tester) async {
      // Test: Calling logout multiple times doesn't cause errors

      await IntegrationTestHelpers.loginAsOfflineUser();
      await userService.initialize();

      await IntegrationTestHelpers.pumpAndSettle(tester, IntegrationTestHelpers.createTestApp());

      expect(userService.isLoggedIn.value, true);

      // Logout once
      await userService.logout();
      expect(userService.isLoggedIn.value, false);

      // Logout again - should not throw
      await userService.logout();
      expect(userService.isLoggedIn.value, false);
    });
  });

  // Note: Online authentication tests (registration, login with Supabase)
  // would require mocking Supabase auth responses and are more complex
  // to set up. These can be added in a future iteration.
}
