import 'package:drift/drift.dart' show Value;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/milestones_dao.dart';
import 'package:ficshelf/core/domain/reading_actions.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../support/test_harness.dart';

void main() {
  late Database db;
  late Settings settings;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    db = createInMemoryDatabase();
    settings = Settings(
      localAuth: TestLocalAuthentication(false),
      secureStore: TestSecureSettingsStore(),
    );
    await settings.initialize();
    getIt
      ..registerSingleton<FicsDao>(db.ficsDao)
      ..registerSingleton<MilestonesDao>(db.milestonesDao)
      ..registerSingleton<Settings>(settings)
      ..registerSingleton<ErrorReporter>(ErrorReporter());
  });

  tearDown(() async {
    await getIt.reset();
    await db.close();
  });

  Future<BuildContext> pumpHost(WidgetTester tester) async {
    late BuildContext captured;
    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                captured = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      ),
    );
    return captured;
  }

  testWidgets('unlocks redemption_arc when finishing an abandoned fic via reading', (tester) async {
    final context = await pumpHost(tester);
    final fic = await db.ficsDao.createFic(
      createTestFicsCompanion(readStatus: ReadStatus.abandoned),
    );

    await changeReadStatus(context, fic, ReadStatus.reading);
    final readingFic = await db.ficsDao.queryFic(fic.id).getSingle();
    expect(await db.milestonesDao.queryUnlocks().get(), isEmpty);

    final finishFuture = changeReadStatus(context, readingFic, ReadStatus.finished);
    await tester.pumpAndSettle();
    await finishFuture;

    final unlocks = await db.milestonesDao.queryUnlocks().get();
    expect(unlocks.map((u) => u.milestoneId), contains('redemption_arc'));
  });

  testWidgets('whispers once per night when stepping forward at chapter 10+ during 00:00-04:30', (
    tester,
  ) async {
    final context = await pumpHost(tester);
    final fic = await db.ficsDao.createFic(
      createTestFicsCompanion(readStatus: ReadStatus.reading, chapters: const Value(30)),
    );

    await saveReadChapter(context, fic, 5, now: DateTime(2026, 11, 29, 2, 15));
    await tester.pump();
    expect(find.byType(M3ESnackbar), findsNothing);

    final ficAtCh9 = fic.copyWith(readChapter: const Value(9));
    await saveReadChapter(context, ficAtCh9, 10, now: DateTime(2026, 11, 29, 14));
    await tester.pump();
    expect(find.byType(M3ESnackbar), findsNothing);

    await saveReadChapter(context, ficAtCh9, 10, now: DateTime(2026, 11, 29, 4, 31));
    await tester.pump();
    expect(find.byType(M3ESnackbar), findsNothing);

    await saveReadChapter(
      context,
      fic.copyWith(readChapter: const Value(12)),
      11,
      now: DateTime(2026, 11, 29, 2, 15),
    );
    await tester.pump();
    expect(find.byType(M3ESnackbar), findsNothing);

    await saveReadChapter(context, ficAtCh9, 10, now: DateTime(2026, 11, 29, 4, 30));
    await tester.pump();
    expect(find.byType(M3ESnackbar), findsOneWidget);

    await saveReadChapter(
      context,
      fic.copyWith(readChapter: const Value(10)),
      11,
      now: DateTime(2026, 11, 29, 4, 30),
    );
    await tester.pump();
    expect(await settings.claimLateNightWhisper(DateTime(2026, 11, 29, 4, 30)), isFalse);
    expect(await settings.claimLateNightWhisper(DateTime(2026, 11, 30)), isTrue);
  });
}
