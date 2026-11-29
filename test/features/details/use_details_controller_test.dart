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

class _ControllerProbe extends HookWidget {
  const new(this.ficId, this.onBuild);

  final String ficId;
  final ValueChanged<DetailsControllerState> onBuild;

  @override
  Widget build(BuildContext context) {
    onBuild(useDetailsController(ficId: ficId));
    return const SizedBox();
  }
}

class _FailingFicsDao extends FicsDao {
  new(super.attachedDatabase);

  @override
  Future<Fic?> updateFic(FicsCompanion fic) => Future.error(StateError('write failed'));

  @override
  Future<Fic?> updateFinishedAt(String id, DateTime? finishedAt) =>
      Future.error(StateError('write failed'));
}

class _RecordingErrorReporter extends ErrorReporter {
  final messages = <String?>[];

  @override
  void handle(dynamic error, StackTrace? stackTrace, {BuildContext? context, String? message}) {
    messages.add(message);
  }
}

void main() {
  late Database db;

  Future<DetailsControllerState> pumpController(WidgetTester tester, String ficId) async {
    late DetailsControllerState state;
    await tester.pumpWidget(_ControllerProbe(ficId, (s) => state = s));
    return state;
  }

  Future<Fic> createFic(WidgetTester tester) async =>
      (await tester.runAsync(() => db.ficsDao.createFic(createTestFicsCompanion())))!;

  Future<Fic> readFic(WidgetTester tester, String id) async =>
      (await tester.runAsync(() => db.ficsDao.queryFic(id).getSingle()))!;

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
  }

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

  testWidgets('onFinishedDateChanged stores the finished date', (tester) async {
    final fic = await createFic(tester);
    final controller = await pumpController(tester, fic.id);
    final finishedAt = DateTime.utc(2025, 3, 14);

    await tester.runAsync(() => controller.onFinishedDateChanged(finishedAt));

    expect((await readFic(tester, fic.id)).finishedAt?.toUtc(), finishedAt);
    await unmount(tester);
  });

  testWidgets('onReviewSaved trims and stores the review, clearing it when blank', (tester) async {
    final fic = await createFic(tester);
    final controller = await pumpController(tester, fic.id);

    expect(await tester.runAsync(() => controller.onReviewSaved('  Loved it  ')), isTrue);
    expect((await readFic(tester, fic.id)).review, 'Loved it');

    expect(await tester.runAsync(() => controller.onReviewSaved('   ')), isTrue);
    expect((await readFic(tester, fic.id)).review, isNull);
    await unmount(tester);
  });

  testWidgets('write failures are reported and onReviewSaved returns false', (tester) async {
    final fic = await createFic(tester);
    await getIt.unregister<FicsDao>();
    getIt.registerSingleton<FicsDao>(_FailingFicsDao(db));
    await getIt.unregister<ErrorReporter>();
    final errorReporter = _RecordingErrorReporter();
    getIt.registerSingleton<ErrorReporter>(errorReporter);
    final controller = await pumpController(tester, fic.id);

    expect(await tester.runAsync(() => controller.onReviewSaved('Loved it')), isFalse);
    await tester.runAsync(() => controller.onFinishedDateChanged(DateTime.utc(2025)));

    expect(errorReporter.messages, [
      "Couldn't save review. Try again",
      "Couldn't update finished date. Try again",
    ]);

    final stored = await readFic(tester, fic.id);
    expect(stored.review, isNull);
    expect(stored.finishedAt, isNull);
    await unmount(tester);
  });
}
