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
          home: Builder(
            builder: (context) {
              captured = context;
              return const SizedBox.shrink();
            },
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
}
