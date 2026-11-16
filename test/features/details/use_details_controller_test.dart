import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/features/details/use_details_controller.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_harness.dart';

class _Probe extends HookWidget {
  const new(this.ficId, this.onUpdate);

  final String ficId;
  final ValueChanged<RefreshUpdate?> onUpdate;

  @override
  Widget build(BuildContext context) {
    onUpdate(useDetailsController(ficId: ficId).unseenUpdate);
    return const SizedBox();
  }
}

void main() {
  late Database db;

  setUp(() {
    db = createInMemoryDatabase();
    getIt
      ..registerSingleton<FicsDao>(db.ficsDao)
      ..registerSingleton<ShelvesDao>(db.shelvesDao)
      ..registerSingleton<RefreshDao>(db.refreshDao)
      ..registerSingleton<ErrorReporter>(ErrorReporter());
  });

  tearDown(() async {
    await getIt.reset();
    await db.close();
  });

  testWidgets('opening details keeps the unseen update for the visit and clears it', (
    tester,
  ) async {
    final fic = await tester.runAsync(() => db.ficsDao.createFic(createTestFicsCompanion()));
    final ficId = fic!.id;
    final now = DateTime.utc(2026);
    await tester.runAsync(
      () => db.refreshDao.recordCheck(
        ficId,
        checkedAt: now,
        nextCheckAt: now,
        consecutiveFailures: 0,
        unseenUpdate: .newChapters,
      ),
    );

    RefreshUpdate? shown;
    await tester.pumpWidget(_Probe(ficId, (update) => shown = update));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();

    expect(shown, RefreshUpdate.newChapters);
    final remaining = await tester.runAsync(() => db.refreshDao.watchUnseenUpdates().first);
    expect(remaining, isEmpty);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
  });
}
