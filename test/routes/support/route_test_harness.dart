import 'dart:typed_data';

import 'package:auto_route/auto_route.dart';
import 'package:dio/dio.dart';
import 'package:ficfetch/ficfetch.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:drift/drift.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/downloads.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/core/network/dto/app_user.dart';
import 'package:ficshelf/core/network/dto/meta.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/features/edit/edit_screen.dart';
import 'package:ficshelf/features/trash/trash_screen.dart';
import 'package:ficshelf/services/bookfusion_service.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:ficshelf/services/trash_service.dart';

import '../../support/dio_stubs.dart';

import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/test_harness.dart';

// Shared setUp/tearDown for all 6 route test files.
void setUpRouteTestDefaults() {
  setUp(() async {
    await resetTestPreferences();
    // FicCover paints with GoogleFonts styles; the fonts are not bundled, so
    // without this each cover attempts a real HTTP fetch inside the FakeAsync
    // test zone, which never completes and hangs the test.
    GoogleFonts.config.allowRuntimeFetching = false;
    CustomShimmer.disableShimmer = true;
    Animate.defaultDuration = .zero;
  });
  tearDown(() {
    CustomShimmer.disableShimmer = false;
    Animate.defaultDuration = const Duration(milliseconds: 300);
  });
}

Future<String?> noopFileSave({
  required String name,
  required Uint8List bytes,
  required String fileExtension,
}) async => null;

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

class FakeFicHubService extends MetadataService {
  final Future<Meta> Function(Uri uri) _onFetchMetadata;

  FakeFicHubService({
    required Settings settings,
    required this._onFetchMetadata,
    FicfetchClient? ficfetch,
    Dio? dio,
    FicFileSaver? fileSaver,
  }) : super(
         settings,
         ficfetch ?? FicfetchClient(MockClient((_) async => http.Response('', 500))),
         dio ?? Dio()
           ..httpClientAdapter = FailingDioAdapter(),
         fileSaver ?? platformFileSave,
       );

  @override
  Future<Meta> fetchFicMetadata(Uri uri) => _onFetchMetadata(uri);
}

class RecordingTrashService extends TrashService {
  final Database db;
  int permanentlyDeleteFicCalls = 0;
  int permanentlyDeleteAllDeletedCalls = 0;

  RecordingTrashService(this.db)
    : super(
        db.ficsDao,
        SupabaseClient(
          'https://test.supabase.co',
          'test-anon-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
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

class BasicRouteDeps {
  final Database db;

  const BasicRouteDeps({required this.db});

  Future<void> dispose() async {
    await resetTestDependencies();
    try {
      await db.close();
    } catch (_) {}
  }
}

class TrashRouteDeps {
  final TestAppHarness harness;
  final RecordingTrashService trashService;

  const TrashRouteDeps({required this.harness, required this.trashService});

  Future<void> dispose() async {
    await harness.dispose();
  }
}

Future<BasicRouteDeps> registerBasicRouteDeps({MetadataService? ficHubService}) async {
  await resetTestDependencies();
  final db = createInMemoryDatabase();
  final settings = Settings(
    localAuth: TestLocalAuthentication(false),
    secureStore: MemorySecureSettingsStore(),
  );
  await settings.initialize();

  getIt.registerSingleton<Database>(db);
  getIt.registerSingleton(db.ficsDao);
  getIt.registerSingleton(db.shelvesDao);
  getIt.registerSingleton<ErrorReporter>(ErrorReporter());
  getIt.registerSingleton<MetadataService>(
    ficHubService ??
        FakeFicHubService(
          settings: settings,
          onFetchMetadata: (_) async => throw Exception('Unexpected FicHub metadata fetch'),
        ),
  );
  getIt.registerSingleton<Settings>(settings);
  getIt.registerSingleton<BookFusionService>(BookFusionService(Dio(), settings));

  return BasicRouteDeps(db: db);
}

Future<TrashRouteDeps> registerTrashRouteDeps({required AppUser currentUser}) async {
  final harness = await registerTestAppHarness(currentUser: currentUser);
  final trashService = RecordingTrashService(harness.database);

  getIt.unregister<TrashService>();
  getIt.registerSingleton<TrashService>(trashService);

  return TrashRouteDeps(harness: harness, trashService: trashService);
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
