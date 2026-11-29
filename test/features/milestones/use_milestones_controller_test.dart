import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/milestones_dao.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/features/milestones/use_milestones_controller.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_harness.dart';

class _Probe extends HookWidget {
  const new({this.onState});

  final void Function(MilestonesControllerState state)? onState;

  @override
  Widget build(BuildContext context) {
    final state = useMilestonesController();
    onState?.call(state);
    return const SizedBox();
  }
}

void main() {
  late Database db;

  setUp(() {
    db = createInMemoryDatabase();
    getIt
      ..registerSingleton<FicsDao>(db.ficsDao)
      ..registerSingleton<MilestonesDao>(db.milestonesDao)
      ..registerSingleton<ErrorReporter>(ErrorReporter());
  });

  tearDown(() async {
    await getIt.reset();
    await db.close();
  });

  testWidgets('marks unseen unlocks as seen only once the screen is left', (tester) async {
    await tester.runAsync(() => db.milestonesDao.insertUnlocks(['fics_1'], DateTime.utc(2024)));
    await tester.pumpWidget(const _Probe());
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();

    final whileOpen = await tester.runAsync(() => db.milestonesDao.queryUnlocks().get());
    expect(whileOpen!.single.seenAt, isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));

    final afterLeaving = await tester.runAsync(() => db.milestonesDao.queryUnlocks().get());
    expect(afterLeaving!.single.seenAt, isNotNull);
  });

  testWidgets('surfaces query errors and recovers on retry', (tester) async {
    late MilestonesControllerState state;
    Future<void> settle() async {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
    }

    await tester.runAsync(() => db.milestonesDao.insertUnlocks(['fics_1'], DateTime.utc(2024)));
    await tester.runAsync(() => db.customStatement('ALTER TABLE fics RENAME TO hidden'));
    await tester.pumpWidget(_Probe(onState: (s) => state = s));
    await settle();

    expect(state.hasError, isTrue);
    expect(state.error, isNotNull);
    expect(state.isLoading, isTrue);

    await tester.pumpWidget(const SizedBox());
    await settle();
    final afterError = await tester.runAsync(() => db.milestonesDao.queryUnlocks().get());
    expect(afterError!.single.seenAt, isNull);

    await tester.pumpWidget(_Probe(onState: (s) => state = s));
    await settle();
    await tester.runAsync(() => db.customStatement('ALTER TABLE hidden RENAME TO fics'));
    state.onRetry();
    await tester.pump();
    await settle();

    expect(state.hasError, isFalse);
    expect(state.isLoading, isFalse);
  });
}
