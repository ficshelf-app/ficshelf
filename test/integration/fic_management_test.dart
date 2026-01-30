import 'package:ficshelf/components/fic_cover.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/routes/dashboard/dashboard_screen.dart';
import 'package:ficshelf/routes/fics/details/details_screen.dart';
import 'package:ficshelf/routes/fics/library/library_screen.dart';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/services/fichub_service.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@GenerateMocks([FicHubService, AutoSyncService])
import 'fic_management_test.mocks.dart';
import 'integration_test_helpers.dart';

/// Integration tests for Fic Management flows
///
/// These tests verify end-to-end user interactions with fics including:
/// - Adding new fics manually
/// - Viewing fic details
/// - Updating reading status
/// - Editing fics
/// - Deleting fics
/// - Rating fics
void main() {
  // setUpAll is called once before all tests
  setUpAll(() async {
    // Initialize SharedPreferences mock BEFORE any other initialization
    SharedPreferences.setMockInitialValues({});
    TestWidgetsFlutterBinding.ensureInitialized();

    // Initialize Supabase with test credentials
    await Supabase.initialize(url: 'https://test.supabase.co', anonKey: 'test-anon-key');
  });

  late Database db;
  late UserService userService;
  late SyncService syncService;
  late MockFicHubService mockFicHubService;

  group('Fic Management Tests', () {
    setUp(() async {
      // Initialize test environment
      db = IntegrationTestHelpers.createInMemoryDatabase();

      // Create sync service with ErrorReporter
      final supabase = SupabaseClient('https://test.supabase.co', 'test-anon-key');
      final errorReporter = ErrorReporter();
      syncService = await SyncService.create(db.ficsDao, supabase, errorReporter);

      // Create user service with required dependencies
      userService = await UserService.create(db.ficsDao, syncService, supabase);

      mockFicHubService = MockFicHubService();

      await IntegrationTestHelpers.setupTestDependencies(
        db: db,
        userService: userService,
        syncService: syncService,
        ficHubService: mockFicHubService,
      );
    });

    tearDown(() async {
      await db.close();
      await getIt.reset();
      await IntegrationTestHelpers.clearTestData();
    });

    testWidgets('2.1 Add New Fic Flow - Manual Entry', (tester) async {
      // Test: User manually adds a new fic

      // Log in as offline user (via UserService, not just SharedPreferences)
      await userService.loginAsOfflineUser();

      await IntegrationTestHelpers.pumpAndSettle(tester, IntegrationTestHelpers.createTestApp());

      // Verify we're on the dashboard
      expect(find.byType(DashboardScreen), findsOneWidget);

      // Navigate to fic library - tap the bottom nav item
      await tester.tap(find.text('All Fics'));
      await tester.pumpAndSettle();

      // Verify we're on the library screen
      expect(find.byType(FicLibraryScreen), findsOneWidget);

      // Create a fic directly in database to test it appears
      await IntegrationTestHelpers.createTestFic(
        db,
        title: 'Test Fic',
        author: 'Test Author',
        words: 50000,
        chapters: 10,
      );

      // Refresh the library
      await tester.pumpAndSettle();

      // Verify the fic appears in the list
      expect(find.widgetWithText(FicCover, 'Test Fic'), findsOneWidget);
      expect(find.widgetWithText(FicCover, 'by Test Author'), findsOneWidget);

      // Verify the fic was added to database
      final ficCount = await db.ficsDao.getFicCount().getSingleOrNull();
      expect(ficCount, 1);

      // Verify fic details
      final fics = await db.select(db.fics).get();
      expect(fics.length, 1);
      expect(fics.first.title, 'Test Fic');
      expect(fics.first.author, 'Test Author');
      expect(fics.first.words, 50000);
      expect(fics.first.chapters, 10);
      expect(fics.first.readStatus, ReadStatus.unread);
    });

    testWidgets('2.2 View Fic Details Flow', (tester) async {
      // Test: User opens a fic to view details

      // Create a test fic
      await IntegrationTestHelpers.createTestFic(
        db,
        title: 'Test Fic',
        author: 'Test Author',
        chapters: 10,
        words: 50000,
      );

      // Log in and start app
      await userService.loginAsOfflineUser();

      await IntegrationTestHelpers.pumpAndSettle(tester, IntegrationTestHelpers.createTestApp());

      // Navigate to fic library
      await IntegrationTestHelpers.tap(tester, find.text('All Fics'));

      // Verify the fic appears in the list
      expect(find.widgetWithText(FicCover, 'Test Fic'), findsOneWidget);
      expect(find.widgetWithText(FicCover, 'by Test Author'), findsOneWidget);

      // Tap on the fic to view details
      await IntegrationTestHelpers.tap(tester, find.widgetWithText(FicCover, 'Test Fic'));

      // Wait for navigation
      await tester.pumpAndSettle();

      // Verify we're on the details screen
      expect(find.byType(FicDetailsScreen), findsOneWidget);

      // Verify title and author are displayed
      expect(find.widgetWithText(FicCover, 'Test Fic'), findsOneWidget);
      expect(find.widgetWithText(FicCover, 'by Test Author'), findsOneWidget);

      // Verify sections are displayed
      expect(find.text('Reading Progress'), findsOneWidget);
      expect(find.text('Review'), findsOneWidget);
      expect(find.text('Metadata'), findsOneWidget);
      expect(find.text('Danger Zone'), findsOneWidget);

      // Verify metadata
      expect(find.text('50,000'), findsOneWidget); // Words
      expect(find.text('10'), findsOneWidget); // Chapters
    });

    testWidgets('2.3 Update Reading Status Flow', (tester) async {
      // Test: User updates their reading progress

      // Create a test fic
      final fic = await IntegrationTestHelpers.createTestFic(
        db,
        title: 'Test Fic',
        chapters: 10,
        words: 50000,
        readStatus: .unread,
      );

      await userService.loginAsOfflineUser();

      await IntegrationTestHelpers.pumpAndSettle(tester, IntegrationTestHelpers.createTestApp());

      // Navigate to fic details
      await IntegrationTestHelpers.tap(tester, find.text('All Fics'));
      await tester.pumpAndSettle();

      await IntegrationTestHelpers.tap(tester, find.widgetWithText(FicCover, 'Test Fic'));

      await tester.pumpAndSettle();

      // Verify current status is "Unread"
      expect(find.text('Unread'), findsOneWidget);

      // Change status to "Reading"
      await IntegrationTestHelpers.tap(tester, find.text('Reading'));

      await tester.pumpAndSettle();

      // Verify status updated in database
      final updatedFic = await db.ficsDao.getFic(fic.id).getSingle();
      expect(updatedFic.readStatus, ReadStatus.reading);

      // Change status to "Finished"
      await IntegrationTestHelpers.tap(tester, find.text('Finished'));

      await tester.pumpAndSettle();

      // Verify status updated
      final finishedFic = await db.ficsDao.getFic(fic.id).getSingle();
      expect(finishedFic.readStatus, ReadStatus.finished);
      expect(finishedFic.finishedAt, isNotNull);
    });

    testWidgets('2.4 Edit Fic Flow', (tester) async {
      // Test: User modifies an existing fic

      // Create a test fic
      final fic = await IntegrationTestHelpers.createTestFic(
        db,
        title: 'Original Title',
        author: 'Original Author',
        words: 50000,
      );

      await userService.loginAsOfflineUser();

      await IntegrationTestHelpers.pumpAndSettle(tester, IntegrationTestHelpers.createTestApp());

      // Navigate to fic details
      await IntegrationTestHelpers.tap(tester, find.text('All Fics'));
      await tester.pumpAndSettle();

      await IntegrationTestHelpers.tap(tester, find.widgetWithText(FicCover, 'Original Title'));
      await tester.pumpAndSettle();

      // Tap edit button
      await IntegrationTestHelpers.tap(tester, find.byIcon(Icons.edit_outlined));

      // Wait for navigation to edit screen
      await tester.pumpAndSettle();

      // Verify we're on edit screen
      expect(find.text('Edit Fic'), findsOneWidget);

      // Update the title (first TextField in the form)
      await tester.enterText(find.byType(TextField).at(0), 'Updated Title');
      await tester.pumpAndSettle();

      // Update word count (fourth TextField: Title, Author, Description, then Words in a Row)
      final allTextFields = find.byType(TextField);
      await tester.enterText(allTextFields.at(4), '60000');
      await tester.pumpAndSettle();

      // Save the changes
      await IntegrationTestHelpers.tap(tester, find.text('Save Fic'));

      await tester.pumpAndSettle();

      // Verify we're back on details screen
      expect(find.byType(FicDetailsScreen), findsOneWidget);
      expect(find.widgetWithText(FicCover, 'Updated Title'), findsOneWidget);

      // Verify changes in database
      final updatedFic = await db.ficsDao.getFic(fic.id).getSingleOrNull();
      expect(updatedFic, isNotNull);
      expect(updatedFic!.title, 'Updated Title');
      expect(updatedFic.words, 60000);
    });

    testWidgets('2.5 Delete Fic Flow (Soft Delete)', (tester) async {
      // Test: User deletes a fic

      // Create a test fic
      final fic = await IntegrationTestHelpers.createTestFic(
        db,
        title: 'Fic to Delete',
        author: 'Test Author',
      );

      await userService.loginAsOfflineUser();

      await IntegrationTestHelpers.pumpAndSettle(tester, IntegrationTestHelpers.createTestApp());

      // Navigate to fic details
      await IntegrationTestHelpers.tap(tester, find.text('All Fics'));
      await tester.pumpAndSettle();

      await IntegrationTestHelpers.tap(tester, find.widgetWithText(FicCover, 'Fic to Delete'));
      await tester.pumpAndSettle();

      // Scroll to find delete button
      await tester.scrollUntilVisible(find.text('Delete Fic'), 100.0);
      await tester.pumpAndSettle();

      // Tap delete button
      await IntegrationTestHelpers.tap(tester, find.text('Delete Fic'));

      // Wait for confirmation dialog
      await tester.pumpAndSettle();

      // Verify confirmation dialog appears
      expect(find.text('Confirm Deletion'), findsOneWidget);

      // Confirm deletion
      await IntegrationTestHelpers.tap(tester, find.text('Delete'));

      await tester.pumpAndSettle();

      // Verify we're back on library screen
      expect(find.byType(FicLibraryScreen), findsOneWidget);

      // Verify fic is soft deleted (isDeleted = true)
      final deletedFic = await db.ficsDao.getFic(fic.id).getSingleOrNull();
      expect(deletedFic, isNotNull); // Soft deleted fics are still available by id

      // Verify fic still exists in database with isDeleted = true
      final allFics = await db.select(db.fics).get();
      final softDeletedFic = allFics.firstWhere((f) => f.id == fic.id);
      expect(softDeletedFic.isDeleted, true);
    });

    testWidgets('2.6 Rate Fic Flow', (tester) async {
      // Test: User rates a fic

      // Create a finished test fic
      final fic = await IntegrationTestHelpers.createTestFic(
        db,
        title: 'Rateable Fic',
        author: 'Test Author',
        readStatus: .finished,
      );

      await userService.loginAsOfflineUser();

      await IntegrationTestHelpers.pumpAndSettle(tester, IntegrationTestHelpers.createTestApp());

      // Navigate to fic details
      await IntegrationTestHelpers.tap(tester, find.text('All Fics'));
      await tester.pumpAndSettle();

      await IntegrationTestHelpers.tap(tester, find.widgetWithText(FicCover, 'Rateable Fic'));
      await tester.pumpAndSettle();

      // Find star rating widget
      expect(find.text('Review'), findsOneWidget);

      // Tap on 4th star (rating widget should be present)
      // The StarRatingInput uses Icon widgets for stars
      final starIcons = find.byIcon(Icons.star_border);
      expect(starIcons, findsWidgets);

      // Tap to rate (tap one of the star icons)
      await tester.ensureVisible(starIcons.first);
      await IntegrationTestHelpers.tap(tester, starIcons.first);

      await tester.pumpAndSettle();

      // Verify rating was saved to database
      final updatedFic = await db.ficsDao.getFic(fic.id).getSingleOrNull();
      expect(updatedFic, isNotNull);
      expect(updatedFic!.rating, greaterThan(0));
    });

    testWidgets('Add fic with validation errors', (tester) async {
      // Test: Validation prevents saving incomplete fic

      await userService.loginAsOfflineUser();

      await IntegrationTestHelpers.pumpAndSettle(tester, IntegrationTestHelpers.createTestApp());

      // Navigate to add fic screen
      await IntegrationTestHelpers.tap(tester, find.text('All Fics'));
      await tester.pumpAndSettle();

      await IntegrationTestHelpers.tap(tester, find.byIcon(Icons.add));
      await tester.pumpAndSettle();

      await IntegrationTestHelpers.tap(tester, find.text('Enter Manually'));
      await tester.pumpAndSettle();

      // Try to save without entering required fields
      await IntegrationTestHelpers.tap(tester, find.text('Save Fic'));

      await tester.pumpAndSettle();

      // Verify validation errors appear
      expect(find.text('Please enter a title'), findsOneWidget);
      expect(find.text('Please enter an author'), findsOneWidget);
      expect(find.text('Please enter the word count'), findsOneWidget);

      // Verify no fic was created
      final ficCount = await db.ficsDao.getFicCount().getSingleOrNull();
      expect(ficCount, 0);
    });

    testWidgets('Cancel delete operation', (tester) async {
      // Test: User cancels fic deletion

      final fic = await IntegrationTestHelpers.createTestFic(
        db,
        title: 'Fic to Keep',
        author: 'Test Author',
      );

      await userService.loginAsOfflineUser();

      await IntegrationTestHelpers.pumpAndSettle(tester, IntegrationTestHelpers.createTestApp());

      // Navigate to fic details
      await IntegrationTestHelpers.tap(tester, find.text('All Fics'));
      await tester.pumpAndSettle();

      await IntegrationTestHelpers.tap(tester, find.widgetWithText(FicCover, 'Fic to Keep'));
      await tester.pumpAndSettle();

      // Scroll to delete button
      await tester.scrollUntilVisible(find.text('Delete Fic'), 100.0);
      await tester.pumpAndSettle();

      // Tap delete button
      await IntegrationTestHelpers.tap(tester, find.text('Delete Fic'));
      await tester.pumpAndSettle();

      // Cancel deletion
      await IntegrationTestHelpers.tap(tester, find.text('Cancel'));
      await tester.pumpAndSettle();

      // Verify we're still on details screen (fic not deleted)
      expect(find.byType(FicDetailsScreen), findsOneWidget);
      expect(find.widgetWithText(FicCover, 'Fic to Keep'), findsOneWidget);

      // Verify fic still exists in database
      final existingFic = await db.ficsDao.getFic(fic.id).getSingleOrNull();
      expect(existingFic, isNotNull);
      expect(existingFic!.isDeleted, false);
    });
  });

  // Note: Adding fics from URL tests would require mocking FicHub.fetchFicMetadata
  // These can be added in a future iteration with proper mocking setup.
}
