import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/milestones_dao.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/features/dashboard/dashboard_screen.dart';
import 'package:ficshelf/features/dashboard/widgets/fic_updates_sheet.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/update_service.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/test_harness.dart';

void main() {
  late Database database;
  late Settings settings;
  late ErrorReporter errorReporter;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    CustomShimmer.disableShimmer = true;
    Animate.defaultDuration = .zero;
    database = createInMemoryDatabase();
    errorReporter = ErrorReporter();
    settings = Settings(
      localAuth: TestLocalAuthentication(true),
      secureStore: TestSecureSettingsStore(),
    );
    await settings.initialize();
    getIt
      ..registerSingleton<Database>(database)
      ..registerSingleton<FicsDao>(database.ficsDao)
      ..registerSingleton<MilestonesDao>(database.milestonesDao)
      ..registerSingleton<RefreshDao>(database.refreshDao)
      ..registerSingleton<ShelvesDao>(database.shelvesDao)
      ..registerSingleton<Settings>(settings)
      ..registerSingleton<ErrorReporter>(errorReporter);
  });

  tearDown(() async {
    CustomShimmer.disableShimmer = false;
    Animate.defaultDuration = const Duration(milliseconds: 300);
    await getIt.reset();
    await database.close();
  });

  Widget createTestWidget() {
    return M3ETheme(
      data: Themes.m3e,
      child: const MaterialApp(home: DashboardScreen()),
    );
  }

  void setupViewport(WidgetTester tester, {Size size = const Size(800, 1600)}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets('renders Dashboard screen with M3E sections and polished stats cards', (
    tester,
  ) async {
    setupViewport(tester);
    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    // Verify app bar title
    expect(find.text('Dashboard'), findsOneWidget);

    // Verify Statistics section and cards
    expect(find.text('Statistics'), findsOneWidget);
    expect(find.text('Fics read'), findsOneWidget);
    expect(find.text('Authors read'), findsOneWidget);
    expect(find.text('Words read'), findsOneWidget);

    // Verify cards are rendered with M3ECard
    expect(find.byType(M3ECard), findsWidgets);

    // Verify Discovery section and polished empty state
    expect(find.text('Discovery'), findsOneWidget);
    expect(find.text('No fics in this category yet.'), findsOneWidget);
    expect(find.byIcon(M3EIcons.inbox), findsOneWidget);
  });

  testWidgets('summarises a fic update, lists it in the sheet and marks it seen', (tester) async {
    setupViewport(tester);
    final fic = await database.ficsDao.createFic(
      createTestFicsCompanion(title: 'Slow Burn', author: 'Jane Smith'),
    );
    await tester.runAsync(
      () => database.refreshDao.recordCheck(
        fic.id,
        checkedAt: DateTime.now(),
        nextCheckAt: DateTime.now(),
        consecutiveFailures: 0,
        unseenUpdate: .newChapters,
      ),
    );

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Slow Burn has new chapters'));
    await tester.pumpAndSettle();

    final sheet = find.byType(FicUpdatesSheet);
    expect(find.descendant(of: sheet, matching: find.text('Updates')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('Slow Burn')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('Jane Smith')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('NEW CHAPTERS')), findsOneWidget);

    await tester.tap(find.text('Mark all seen'));
    await tester.pumpAndSettle();

    expect(sheet, findsNothing);
    expect(find.text('Slow Burn has new chapters'), findsNothing);
    final remaining = await tester.runAsync(() => database.refreshDao.watchUnseenUpdates().first);
    expect(remaining, isEmpty);
  });

  testWidgets('renders Quick Update carousel and Discovery list when fics exist', (tester) async {
    setupViewport(tester);

    await database.ficsDao.createFic(
      createTestFicsCompanion(
        title: 'Star Wars: A New Dawn',
        author: 'John Doe',
        readStatus: ReadStatus.reading,
        words: 50000,
        chapters: const Value(10),
        readChapter: const Value(4),
      ),
    );

    await database.ficsDao.createFic(
      createTestFicsCompanion(
        title: 'Harry Potter and the Secret',
        author: 'Jane Smith',
        readStatus: ReadStatus.unread,
        words: 25000,
      ),
    );

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    // Quick Update carousel should now be visible
    expect(find.text('Currently reading'), findsOneWidget);
    expect(find.text('Star Wars: A New Dawn'), findsOneWidget);
    expect(find.text('John Doe'), findsOneWidget);

    // Discovery section should show the unread fic
    expect(find.text('Discovery'), findsOneWidget);
    expect(find.text('Harry Potter and the Secret'), findsOneWidget);
    expect(find.text('by Jane Smith · 25K words · Unread'), findsOneWidget);
  });

  testWidgets('switches Discovery to recently finished fics', (tester) async {
    setupViewport(tester);
    await database.ficsDao.createFic(
      createTestFicsCompanion(title: 'Fresh Arrival', readStatus: ReadStatus.unread),
    );
    await database.ficsDao.createFic(
      createTestFicsCompanion(title: 'Done And Dusted', readStatus: ReadStatus.finished),
    );

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();
    expect(find.text('Fresh Arrival'), findsOneWidget);
    expect(find.text('Done And Dusted'), findsNothing);

    await tester.tap(find.text('Recently finished').first);
    await tester.pumpAndSettle();

    expect(find.text('Done And Dusted'), findsOneWidget);
    expect(find.text('Fresh Arrival'), findsNothing);
  });

  testWidgets('wide layout shows reading, shelves, milestones and both discovery lists', (
    tester,
  ) async {
    setupViewport(tester, size: const Size(1400, 1000));
    final reading = await database.ficsDao.createFic(
      createTestFicsCompanion(
        title: 'Midway Through',
        readStatus: ReadStatus.reading,
        chapters: const Value(10),
        readChapter: const Value(4),
      ),
    );
    await database.ficsDao.createFic(
      createTestFicsCompanion(title: 'Fresh Arrival', readStatus: ReadStatus.unread),
    );
    await database.ficsDao.createFic(
      createTestFicsCompanion(title: 'Done And Dusted', readStatus: ReadStatus.finished),
    );
    final shelf = await database.shelvesDao.createShelf(createTestShelfCompanion(name: 'Comfort'));
    await database.shelvesDao.setFicShelves(reading.id, [shelf.id]);

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Currently reading'), findsOneWidget);
    expect(find.text('Midway Through'), findsOneWidget);
    expect(find.text('Comfort'), findsOneWidget);
    expect(find.text('Milestones'), findsOneWidget);
    expect(find.text('Fresh Arrival'), findsOneWidget);
    expect(find.text('Done And Dusted'), findsOneWidget);
    expect(find.byIcon(M3EIcons.refresh_rounded), findsOneWidget);
  });

  testWidgets('compact layout shows milestones progress and shelves', (tester) async {
    setupViewport(tester);
    final fic = await database.ficsDao.createFic(createTestFicsCompanion(title: 'Shelved Fic'));
    final shelf = await database.shelvesDao.createShelf(createTestShelfCompanion(name: 'Comfort'));
    await database.shelvesDao.setFicShelves(fic.id, [shelf.id]);

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Milestones'), findsOneWidget);
    expect(find.textContaining('unlocked'), findsOneWidget);
    expect(find.text('Shelves'), findsOneWidget);
    expect(find.text('Comfort'), findsOneWidget);
  });

  testWidgets('milestones card ignores unlocks for retired milestones', (tester) async {
    setupViewport(tester);
    await database.milestonesDao.insertUnlocks(['tracking_ongoing'], DateTime(2026));

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(find.textContaining('unlocked'), findsOneWidget);
    expect(find.text('1 new'), findsNothing);
  });

  testWidgets('tapping Words read card cycles through word equivalents', (tester) async {
    setupViewport(tester);
    await database.ficsDao.createFic(
      createTestFicsCompanion(
        words: 1084170,
        readStatus: ReadStatus.finished,
        finishedAt: Value(DateTime.now().toUtc()),
      ),
    );

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Words read'), findsOneWidget);
    expect(find.text('1,084,170'), findsOneWidget);

    await tester.tap(find.text('Words read'));
    await tester.pumpAndSettle();
    expect(find.text('Reading time'), findsOneWidget);
    expect(find.text('72h 17m'), findsOneWidget);

    await tester.tap(find.text('Reading time'));
    await tester.pumpAndSettle();
    expect(find.text('Novels (~80k)'), findsOneWidget);
    expect(find.text('13.6'), findsOneWidget);

    await tester.tap(find.text('Novels (~80k)'));
    await tester.pumpAndSettle();
    expect(find.text('Lord of the Rings'), findsOneWidget);
    expect(find.text('2.3×'), findsOneWidget);

    await tester.tap(find.text('Lord of the Rings'));
    await tester.pumpAndSettle();
    expect(find.text('Harry Potter series'), findsOneWidget);
    expect(find.text('1×'), findsOneWidget);

    await tester.tap(find.text('Harry Potter series'));
    await tester.pumpAndSettle();
    expect(find.text('Words read'), findsOneWidget);
  });

  testWidgets('shows one-time personal project banner and hides it once dismissed', (tester) async {
    setupViewport(tester);

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Personal project'), findsOneWidget);
    expect(
      find.text('FicShelf is a hobby project, so no support or uptime is guaranteed.'),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(M3EIcons.close));
    await tester.pumpAndSettle();

    expect(find.text('Personal project'), findsNothing);
    expect(settings.personalProjectNoticeDismissed.value, isTrue);
  });

  testWidgets('shows update available banner in deck and dismisses it', (tester) async {
    setupViewport(tester);
    settings.personalProjectNoticeDismissed.value = true;
    final updateService = UpdateService(
      settings,
      MockClient(
        (_) async => http.Response(
          jsonEncode({
            'tag_name': 'v1.2.0',
            'html_url': 'https://github.com/ficshelf-app/ficshelf/releases/tag/v1.2.0',
          }),
          200,
        ),
      ),
      currentVersion: '1.0.5',
      isAndroidOverride: true,
    );
    await updateService.checkIfDue();
    getIt.registerSingleton<UpdateService>(updateService);

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Update available (1.2.0)'), findsOneWidget);
    expect(find.text('Tap to open the latest release on GitHub.'), findsOneWidget);

    await tester.tap(find.byIcon(M3EIcons.close));
    await tester.pumpAndSettle();

    expect(find.text('Update available (1.2.0)'), findsNothing);
    expect(settings.dismissedUpdateVersion, '1.2.0');
  });

  testWidgets('shows one-time Android app banner on mobile web and hides it once dismissed', (
    tester,
  ) async {
    setupViewport(tester);
    settings.personalProjectNoticeDismissed.value = true;

    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: const MaterialApp(home: DashboardScreen(isAndroidWebOverride: true)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Android app available'), findsOneWidget);

    await tester.tap(find.byIcon(M3EIcons.close));
    await tester.pumpAndSettle();

    expect(find.text('Android app available'), findsNothing);
    expect(settings.androidAppNoticeDismissed.value, isTrue);
  });
}
