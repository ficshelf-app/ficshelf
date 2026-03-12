import 'package:auto_route/auto_route.dart';
import 'package:drift/drift.dart';
import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/routes/dashboard/dashboard_screen.dart';
import 'package:ficshelf/routes/fics/details/details_screen.dart';
import 'package:ficshelf/routes/fics/library/components/library_item.dart';
import 'package:ficshelf/routes/fics/library/library_screen.dart';
import 'package:ficshelf/services/fichub_service.dart';
import 'package:ficshelf/services/haptics_service.dart';
import 'package:ficshelf/services/milestone_service.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../support/test_harness.dart';

class _NoopFileSaver implements FicFileSaver {
  @override
  Future<String?> save({
    required String name,
    required Uint8List bytes,
    required String fileExtension,
  }) async {
    return null;
  }
}

class _WidgetDeps {
  final Database db;
  final MilestoneService milestoneService;

  const _WidgetDeps({required this.db, required this.milestoneService});

  Future<void> dispose() async {
    await resetTestDependencies();
  }
}

Future<_WidgetDeps> _registerWidgetDeps() async {
  await resetTestDependencies();
  final db = createInMemoryDatabase();
  final milestoneService = await MilestoneService.create();

  getIt.registerSingleton<Database>(db);
  getIt.registerSingleton(db.ficsDao);
  getIt.registerSingleton(db.shelvesDao);
  getIt.registerSingleton<ErrorReporter>(ErrorReporter());
  getIt.registerSingleton<HapticsService>(HapticsService());
  getIt.registerSingleton<MilestoneService>(milestoneService);
  getIt.registerSingleton<FicHubService>(FicHubService(fileSaver: _NoopFileSaver()));

  return _WidgetDeps(db: db, milestoneService: milestoneService);
}

Future<void> _pumpRouter(
  WidgetTester tester,
  RootStackRouter router, {
  Duration settleFor = const Duration(milliseconds: 250),
}) async {
  tester.view.physicalSize = const Size(1200, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  addTearDown(() async {
    if (getIt.isRegistered<Database>()) {
      await getIt<Database>().close();
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.idle();
    await tester.pump();
  });

  await tester.pumpWidget(
    TickerMode(enabled: false, child: MaterialApp.router(routerConfig: router.config())),
  );
  await tester.pump();
  await tester.pump(settleFor);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1));
}

RootStackRouter _buildLibraryRouter({String? q, String? status, String? shelf, int? wordsMin}) {
  return .build(
    routes: [
      NamedRouteDef(
        name: LibraryRoute.name,
        path: '/',
        initial: true,
        builder: (_, _) => LibraryScreen(q: q, status: status, shelf: shelf, wordsMin: wordsMin),
      ),
      NamedRouteDef(
        name: DetailsRoute.name,
        path: '/details/:ficId',
        builder: (_, data) {
          final args = data.argsAs<DetailsRouteArgs>();
          return Scaffold(body: Text('Details Stub ${args.ficId}'));
        },
      ),
    ],
  );
}

RootStackRouter _buildDetailsRouter(String ficId) {
  return .build(
    routes: [
      NamedRouteDef(
        name: DetailsRoute.name,
        path: '/',
        initial: true,
        builder: (_, _) => DetailsScreen(ficId: ficId),
      ),
      NamedRouteDef(
        name: LibraryRoute.name,
        path: '/library',
        builder: (_, data) =>
            Scaffold(body: Text('Library Stub ${data.queryParams.optString('q') ?? ''}')),
      ),
      NamedRouteDef(
        name: EditRoute.name,
        path: '/edit/:ficId',
        builder: (_, _) => const Scaffold(body: Text('Edit Stub')),
      ),
    ],
  );
}

RootStackRouter _buildDashboardRouter({
  DateTime? start,
  DateTime? end,
  String? preset,
  bool parseFromRoute = false,
}) {
  return .build(
    routes: [
      NamedRouteDef(
        name: DashboardRoute.name,
        path: '/',
        initial: true,
        builder: (_, data) {
          if (parseFromRoute) {
            final query = data.queryParams;
            return DashboardScreen(
              start: query.get('start'),
              end: query.get('end'),
              preset: query.optString('preset'),
              category: query.optString('category'),
            );
          }

          return DashboardScreen(start: start, end: end, preset: preset);
        },
      ),
      NamedRouteDef(
        name: DetailsRoute.name,
        path: '/details/:ficId',
        builder: (_, data) {
          final args = data.argsAs<DetailsRouteArgs>();
          return Scaffold(body: Text('Details Stub ${args.ficId}'));
        },
      ),
      NamedRouteDef(
        name: LibraryRoute.name,
        path: '/library',
        builder: (_, data) =>
            Scaffold(body: Text('Library Stub ${data.queryParams.optString('status') ?? ''}')),
      ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await resetTestPreferences();
    CustomShimmer.disableShimmer = true;
    Animate.defaultDuration = .zero;
  });

  tearDown(() {
    CustomShimmer.disableShimmer = false;
    Animate.defaultDuration = const Duration(milliseconds: 300);
  });

  group('LibraryScreen', () {
    testWidgets('renders primary controls, active shelf metadata, and active filter count', (
      tester,
    ) async {
      final deps = await _registerWidgetDeps();
      addTearDown(deps.dispose);

      final shelf = await deps.db.shelvesDao.createShelf(
        createTestShelfCompanion(
          id: const Value('shelf-1'),
          name: 'Favorites',
          color: const Value('red'),
          icon: const Value('favorite'),
        ),
      );
      final fic = await deps.db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'fic-1',
          title: 'Library Fic',
          words: 2000,
          readStatus: .finished,
        ),
      );
      await deps.db.shelvesDao.assignFicToShelf(fic.id, shelf.id);

      await _pumpRouter(
        tester,
        _buildLibraryRouter(status: ReadStatus.finished.value, shelf: shelf.id, wordsMin: 1000),
      );

      expect(find.text('Favorites'), findsOneWidget);
      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(find.text('Filters'), findsOneWidget);
      expect(find.text('Sort'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('shows empty and no-results indicators for the appropriate states', (tester) async {
      final emptyDeps = await _registerWidgetDeps();
      addTearDown(emptyDeps.dispose);

      await _pumpRouter(
        tester,
        _buildLibraryRouter(),
        settleFor: const Duration(milliseconds: 600),
      );
      expect(find.text('Your library awaits!'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());

      final noResultsDeps = await _registerWidgetDeps();
      addTearDown(noResultsDeps.dispose);
      await noResultsDeps.db.ficsDao.createFic(
        createTestFicsCompanion(title: 'Existing Fic', author: 'Author'),
      );

      await _pumpRouter(
        tester,
        _buildLibraryRouter(q: 'missing-query'),
        settleFor: const Duration(milliseconds: 600),
      );

      expect(find.text('No matching fics!'), findsOneWidget);
    });

    testWidgets('navigates to details when a library item is tapped', (tester) async {
      final deps = await _registerWidgetDeps();
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(id: 'fic-nav', title: 'Navigable Fic'),
      );

      final router = _buildLibraryRouter();
      await _pumpRouter(tester, router, settleFor: const Duration(milliseconds: 700));

      await tester.tap(find.byType(LibraryItem).first);
      await tester.pump(const Duration(milliseconds: 300));

      expect(router.current.name, DetailsRoute.name);
    });
  });

  group('DetailsScreen', () {
    testWidgets('shows the loaded state with download action when a source exists', (tester) async {
      final deps = await _registerWidgetDeps();
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'fic-details',
          title: 'Detailed Fic',
          description: const Value('A long summary'),
          source: const Value('https://archiveofourown.org/works/99'),
          tags: '["tag-one"]',
        ),
      );

      final router = _buildDetailsRouter('fic-details');
      await _pumpRouter(tester, router, settleFor: const Duration(milliseconds: 800));

      expect(find.text('Detailed Fic'), findsWidgets);
      expect(find.text('Download eBook'), findsOneWidget);
    });

    testWidgets('hides download when there is no source', (tester) async {
      final deps = await _registerWidgetDeps();
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'fic-no-source',
          title: 'Local Only Fic',
          description: const Value('No source'),
        ),
      );

      await _pumpRouter(
        tester,
        _buildDetailsRouter('fic-no-source'),
        settleFor: const Duration(milliseconds: 700),
      );

      expect(find.text('Local Only Fic'), findsWidgets);
      expect(find.text('Download eBook'), findsNothing);
    });

    testWidgets('navigates from tag chips to library and from edit action to edit screen', (
      tester,
    ) async {
      final deps = await _registerWidgetDeps();
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'fic-tags',
          title: 'Tagged Fic',
          description: const Value('Has tags'),
          source: const Value('https://archiveofourown.org/works/101'),
          tags: '["tag-one","tag-two"]',
        ),
      );

      final router = _buildDetailsRouter('fic-tags');
      await _pumpRouter(tester, router, settleFor: const Duration(milliseconds: 700));

      final tagChip = find.ancestor(of: find.text('tag-one'), matching: find.byType(ActionChip));
      await tester.ensureVisible(tagChip);
      await tester.tap(tagChip);
      await tester.pump(const Duration(milliseconds: 300));
      expect(router.current.name, LibraryRoute.name);
      expect(router.current.queryParams.optString('q'), 'tag-one');

      final editRouter = _buildDetailsRouter('fic-tags');
      await _pumpRouter(tester, editRouter, settleFor: const Duration(milliseconds: 700));

      final editButton = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Edit'));
      editButton.onPressed!.call();
      await tester.pump(const Duration(milliseconds: 300));
      expect(editRouter.current.name, EditRoute.name);
    });
  });

  group('DashboardScreen', () {
    testWidgets('shows quick update when currently reading exists', (tester) async {
      final deps = await _registerWidgetDeps();
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(id: 'reading-fic', title: 'Current Read', readStatus: .reading),
      );

      await _pumpRouter(
        tester,
        _buildDashboardRouter(),
        settleFor: const Duration(milliseconds: 700),
      );

      expect(find.text('Quick Update'), findsOneWidget);
      expect(find.text('Current Read'), findsWidgets);
    });

    testWidgets('renders custom date label from route params', (tester) async {
      final deps = await _registerWidgetDeps();
      addTearDown(deps.dispose);

      await _pumpRouter(
        tester,
        _buildDashboardRouter(
          start: DateTime(2024, 1, 1),
          end: DateTime(2024, 1, 31),
          preset: 'custom',
        ),
        settleFor: const Duration(milliseconds: 600),
      );

      expect(find.textContaining('1/1/2024'), findsOneWidget);
      expect(find.textContaining('1/31/2024'), findsOneWidget);
    });

    testWidgets('shows milestone banner and dismisses it', (tester) async {
      final deps = await _registerWidgetDeps();
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(id: 'milestone-fic', title: 'First Fic'),
      );

      await _pumpRouter(
        tester,
        _buildDashboardRouter(),
        settleFor: const Duration(milliseconds: 800),
      );

      expect(find.text('Milestone Unlocked!'), findsOneWidget);

      final dismissButton = tester.widget<IconButton>(find.byType(IconButton).first);
      dismissButton.onPressed!.call();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Milestone Unlocked!'), findsNothing);
    });

    testWidgets('switches discovery category from latest to recently finished', (tester) async {
      final deps = await _registerWidgetDeps();
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(id: 'latest-fic', title: 'Latest Fic', readStatus: .unread),
      );
      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'finished-fic',
          title: 'Finished Fic',
          readStatus: .finished,
          finishedAt: Value(DateTime.now()),
        ),
      );

      await _pumpRouter(
        tester,
        _buildDashboardRouter(parseFromRoute: true),
        settleFor: const Duration(milliseconds: 800),
      );

      expect(find.text('Latest Fic'), findsOneWidget);

      await tester.tap(find.text('Recently Finished'));
      await tester.pumpAndSettle();

      expect(find.text('Finished Fic'), findsOneWidget);
      expect(find.text('Latest Fic'), findsNothing);
    });
  });
}
