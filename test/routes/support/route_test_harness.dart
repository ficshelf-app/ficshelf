import 'dart:typed_data';

import 'package:auto_route/auto_route.dart';
import 'package:drift/drift.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/models/app_user.dart';
import 'package:ficshelf/models/meta.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/routes/dashboard/dashboard_screen.dart';
import 'package:ficshelf/routes/fics/details/details_screen.dart';
import 'package:ficshelf/routes/fics/edit/edit_screen.dart';
import 'package:ficshelf/routes/fics/library/library_screen.dart';
import 'package:ficshelf/routes/fics/trash/trash_screen.dart';
import 'package:ficshelf/routes/shelves/shelves_screen.dart';
import 'package:ficshelf/services/bookfusion_service.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:ficshelf/services/haptics_service.dart';
import 'package:ficshelf/services/kindle_email_service.dart';
import 'package:ficshelf/services/milestone_service.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:ficshelf/utils/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/test_harness.dart';

class NoopFileSaver implements FicFileSaver {
  @override
  Future<String?> save({
    required String name,
    required Uint8List bytes,
    required String fileExtension,
  }) async {
    return null;
  }
}

class MemorySecureSettingsStore implements SecureSettingsStore {
  final Map<String, String> values = {};

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

class RecordingHapticsService extends HapticsService {
  int lightCount = 0;
  int mediumCount = 0;
  int heavyCount = 0;
  int selectionCount = 0;

  @override
  Future<void> light() async {
    lightCount++;
  }

  @override
  Future<void> medium() async {
    mediumCount++;
  }

  @override
  Future<void> heavy() async {
    heavyCount++;
  }

  @override
  Future<void> selection() async {
    selectionCount++;
  }
}

class FakeFicHubService extends MetadataService {
  final Future<Meta> Function(Uri uri) _onFetchMetadata;

  FakeFicHubService({required Future<Meta> Function(Uri uri) onFetchMetadata})
    : _onFetchMetadata = onFetchMetadata,
      super();

  @override
  Future<Meta> fetchFicMetadata(Uri uri) => _onFetchMetadata(uri);
}

class RecordingSyncService extends SyncService {
  final Database db;
  int permanentlyDeleteFicCalls = 0;
  int permanentlyDeleteAllDeletedCalls = 0;

  RecordingSyncService(this.db)
    : super(
        db.ficsDao,
        db.shelvesDao,
        SupabaseClient(
          'https://test.supabase.co',
          'test-anon-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
        ErrorReporter(),
      );

  @override
  Future<void> permanentlyDeleteFic(String ficId) async {
    permanentlyDeleteFicCalls++;
    await db.ficsDao.permanentlyDeleteFic(ficId);
  }

  @override
  Future<void> permanentlyDeleteAllDeleted() async {
    permanentlyDeleteAllDeletedCalls++;
    await db.ficsDao.permanentlyDeleteAllDeleted();
  }
}

class WidgetRouteDeps {
  final Database db;
  final MilestoneService milestoneService;

  const WidgetRouteDeps({required this.db, required this.milestoneService});

  Future<void> dispose() async {
    await resetTestDependencies();
  }
}

class BasicRouteDeps {
  final Database db;
  final RecordingHapticsService haptics;

  const BasicRouteDeps({required this.db, required this.haptics});

  Future<void> dispose() async {
    await resetTestDependencies();
    try {
      await db.close();
    } catch (_) {}
  }
}

class TrashRouteDeps {
  final TestAppHarness harness;
  final RecordingHapticsService haptics;
  final RecordingSyncService syncService;

  const TrashRouteDeps({required this.harness, required this.haptics, required this.syncService});

  Future<void> dispose() async {
    await harness.dispose();
  }
}

Future<WidgetRouteDeps> registerWidgetRouteDeps() async {
  await resetTestDependencies();
  final db = createInMemoryDatabase();
  final milestoneService = await MilestoneService.create();
  final settings = Settings(
    localAuth: TestLocalAuthentication(false),
    secureStore: MemorySecureSettingsStore(),
  );
  await settings.initialize();

  getIt.registerSingleton<Database>(db);
  getIt.registerSingleton(db.ficsDao);
  getIt.registerSingleton(db.shelvesDao);
  getIt.registerSingleton<ErrorReporter>(ErrorReporter());
  getIt.registerSingleton<HapticsService>(HapticsService());
  getIt.registerSingleton<MilestoneService>(milestoneService);
  getIt.registerSingleton<MetadataService>(MetadataService(fileSaver: NoopFileSaver()));
  getIt.registerSingleton<Settings>(settings);
  getIt.registerSingleton<BookFusionService>(BookFusionService(settings: settings));
  getIt.registerSingleton<KindleEmailService>(KindleEmailService(settings: settings));

  return WidgetRouteDeps(db: db, milestoneService: milestoneService);
}

Future<BasicRouteDeps> registerBasicRouteDeps({MetadataService? ficHubService}) async {
  await resetTestDependencies();
  final db = createInMemoryDatabase();
  final haptics = RecordingHapticsService();
  final settings = Settings(
    localAuth: TestLocalAuthentication(false),
    secureStore: MemorySecureSettingsStore(),
  );
  await settings.initialize();

  getIt.registerSingleton<Database>(db);
  getIt.registerSingleton(db.ficsDao);
  getIt.registerSingleton(db.shelvesDao);
  getIt.registerSingleton<ErrorReporter>(ErrorReporter());
  getIt.registerSingleton<HapticsService>(haptics);
  getIt.registerSingleton<MetadataService>(
    ficHubService ??
        FakeFicHubService(
          onFetchMetadata: (_) async => throw Exception('Unexpected FicHub metadata fetch'),
        ),
  );
  getIt.registerSingleton<Settings>(settings);
  getIt.registerSingleton<BookFusionService>(BookFusionService(settings: settings));
  getIt.registerSingleton<KindleEmailService>(KindleEmailService(settings: settings));

  return BasicRouteDeps(db: db, haptics: haptics);
}

Future<TrashRouteDeps> registerTrashRouteDeps({required AppUser currentUser}) async {
  final harness = await registerTestAppHarness(currentUser: currentUser);
  final haptics = RecordingHapticsService();
  final syncService = RecordingSyncService(harness.database);

  getIt.unregister<SyncService>();
  getIt.registerSingleton<SyncService>(syncService);
  getIt.registerSingleton<HapticsService>(haptics);

  return TrashRouteDeps(harness: harness, haptics: haptics, syncService: syncService);
}

Future<void> pumpRoute(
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
      try {
        await getIt<Database>().close();
      } catch (_) {}
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.idle();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
  });

  await tester.pumpWidget(
    TickerMode(enabled: false, child: MaterialApp.router(routerConfig: router.config())),
  );
  await tester.pump();
  await tester.pump(settleFor);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1));
}

RootStackRouter buildLibraryRouter({String? q, String? status, String? shelf, int? wordsMin}) {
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

RootStackRouter buildDetailsRouter(String ficId) {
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

RootStackRouter buildDashboardRouter({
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

RootStackRouter buildShelvesRouter() {
  return .build(
    routes: [
      NamedRouteDef(
        name: ShelvesRoute.name,
        path: '/',
        initial: true,
        builder: (_, _) => const ShelvesScreen(),
      ),
      NamedRouteDef(
        name: LibraryRoute.name,
        path: '/library',
        builder: (_, data) =>
            Scaffold(body: Text('Library Shelf ${data.queryParams.optString('shelf') ?? ''}')),
      ),
    ],
  );
}

RootStackRouter buildTrashRouter() {
  return .build(
    routes: [
      NamedRouteDef(
        name: TrashRoute.name,
        path: '/',
        initial: true,
        builder: (_, _) => const TrashScreen(),
      ),
    ],
  );
}

RootStackRouter buildEditRouter({String? ficId, String? url}) {
  return .build(
    routes: [
      NamedRouteDef(
        name: EditRoute.name,
        path: '/',
        initial: true,
        builder: (_, _) => EditScreen(ficId: ficId, url: url),
      ),
    ],
  );
}

Future<void> enterTextFieldAt(WidgetTester tester, int index, String value) async {
  final field = find.byType(TextFormField).at(index);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pump();
}

String textFieldValueAt(WidgetTester tester, int index) {
  final field = tester.widget<TextFormField>(find.byType(TextFormField).at(index));
  return field.controller?.text ?? '';
}

Future<void> tapPrimaryDialogAction(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(FilledButton, label).last);
  await tester.pump();
}

Future<void> settleFrames(
  WidgetTester tester, {
  Duration duration = const Duration(milliseconds: 1),
}) async {
  await tester.idle();
  await tester.pump();
  await tester.pump(duration);
}
