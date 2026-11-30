import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/model/fic_status.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_harness.dart';

void main() {
  group('RefreshDao', () {
    late Database db;
    final now = DateTime.utc(2026, 6, 1, 12);
    var sourceCounter = 0;

    setUp(() {
      db = createInMemoryDatabase();
    });

    tearDown(() async {
      await db.close();
    });

    Future<String> seedFic({
      FicStatus status = .ongoing,
      Value<String?>? source,
      bool isDeleted = false,
    }) async {
      final fic = await db.ficsDao.createFic(
        createTestFicsCompanion(
          status: status,
          source: source ?? Value('https://archiveofourown.org/works/${++sourceCounter}'),
          isDeleted: isDeleted,
        ),
      );
      return fic.id;
    }

    Future<void> scheduleAt(String ficId, DateTime nextCheckAt, {RefreshUpdate? unseen}) {
      return db.refreshDao.recordCheck(
        ficId,
        checkedAt: now.subtract(const Duration(days: 1)),
        nextCheckAt: nextCheckAt,
        consecutiveFailures: 0,
        unseenUpdate: unseen,
      );
    }

    Future<FicRefreshState> stateOf(String ficId) {
      return (db.select(db.ficRefreshStates)..where((t) => t.ficId.equals(ficId))).getSingle();
    }

    test('dueOngoingFics returns only due ongoing fics with a source', () async {
      final neverChecked = await seedFic();
      final overdue = await seedFic();
      final dueExactlyNow = await seedFic();
      final future = await seedFic();
      await seedFic(status: .complete);
      await seedFic(isDeleted: true);
      await seedFic(source: const Value(null));
      await seedFic(source: const Value(''));
      await scheduleAt(overdue, now.subtract(const Duration(hours: 1)));
      await scheduleAt(dueExactlyNow, now);
      await scheduleAt(future, now.add(const Duration(hours: 1)));

      final due = await db.refreshDao.dueOngoingFics(now);

      expect(due.map((d) => d.fic.id), unorderedEquals([neverChecked, overdue, dueExactlyNow]));
      expect(due.firstWhere((d) => d.fic.id == neverChecked).state, isNull);
      expect(due.firstWhere((d) => d.fic.id == overdue).state?.ficId, overdue);
      expect(await db.refreshDao.countDue(now), 3);
    });

    test('dueOngoingFics orders by nextCheckAt with nulls first and honours limit', () async {
      final later = await seedFic();
      final earlier = await seedFic();
      final unchecked = await seedFic();
      await scheduleAt(later, now.subtract(const Duration(hours: 1)));
      await scheduleAt(earlier, now.subtract(const Duration(days: 2)));

      final due = await db.refreshDao.dueOngoingFics(now);
      final limited = await db.refreshDao.dueOngoingFics(now, limit: 2);

      expect(due.map((d) => d.fic.id), [unchecked, earlier, later]);
      expect(limited.map((d) => d.fic.id), [unchecked, earlier]);
    });

    test('recordCheck upserts and keeps an unseen update across quiet checks', () async {
      final id = await seedFic();
      await db.refreshDao.recordCheck(
        id,
        checkedAt: now,
        nextCheckAt: now.add(const Duration(days: 1)),
        consecutiveFailures: 2,
        lastError: 'timeout',
        unseenUpdate: .newChapters,
      );
      await db.refreshDao.recordCheck(
        id,
        checkedAt: now.add(const Duration(days: 1)),
        nextCheckAt: now.add(const Duration(days: 2)),
        consecutiveFailures: 0,
      );

      final state = await stateOf(id);
      expect(state.lastCheckedAt!.isAtSameMomentAs(now.add(const Duration(days: 1))), isTrue);
      expect(state.nextCheckAt!.isAtSameMomentAs(now.add(const Duration(days: 2))), isTrue);
      expect(state.consecutiveFailures, 0);
      expect(state.lastError, isNull);
      expect(state.unseenUpdate, RefreshUpdate.newChapters);
    });

    test('recordCheck prefers completed over new chapters in either order', () async {
      final completedFirst = await seedFic();
      final chaptersFirst = await seedFic();
      await scheduleAt(completedFirst, now, unseen: .completed);
      await scheduleAt(completedFirst, now, unseen: .newChapters);
      await scheduleAt(chaptersFirst, now, unseen: .newChapters);
      await scheduleAt(chaptersFirst, now, unseen: .completed);

      expect((await stateOf(completedFirst)).unseenUpdate, RefreshUpdate.completed);
      expect((await stateOf(chaptersFirst)).unseenUpdate, RefreshUpdate.completed);
    });

    test('watchUnseenUpdates emits updates and drops cleared ones', () async {
      final chapters = await seedFic();
      final completed = await seedFic();
      final quiet = await seedFic();
      await scheduleAt(quiet, now);
      final emitted = expectLater(
        db.refreshDao.watchUnseenUpdates(),
        emitsInOrder([
          <String, RefreshUpdate>{},
          emitsThrough({chapters: RefreshUpdate.newChapters, completed: RefreshUpdate.completed}),
          emitsThrough({completed: RefreshUpdate.completed}),
        ]),
      );

      await pumpEventQueue();
      await scheduleAt(chapters, now, unseen: .newChapters);
      await scheduleAt(completed, now, unseen: .completed);
      await pumpEventQueue();
      await db.refreshDao.clearUnseenUpdate(chapters);
      await emitted;
      expect((await stateOf(chapters)).nextCheckAt!.isAtSameMomentAs(now), isTrue);
    });

    test('watchUnseenUpdates stays quiet when a check changes no badge', () async {
      final badged = await seedFic();
      final quiet = await seedFic();
      await scheduleAt(badged, now, unseen: .newChapters);
      final emissions = <Map<String, RefreshUpdate>>[];
      final subscription = db.refreshDao.watchUnseenUpdates().listen(emissions.add);
      await pumpEventQueue();

      await scheduleAt(quiet, now);
      await scheduleAt(quiet, now.add(const Duration(hours: 1)));
      await pumpEventQueue();
      await subscription.cancel();

      expect(emissions, [
        {badged: RefreshUpdate.newChapters},
      ]);
    });

    test('watchUnseenUpdateFics lists live fics newest check first', () async {
      final older = await seedFic();
      final newer = await seedFic();
      final deleted = await seedFic(isDeleted: true);
      final quiet = await seedFic();
      Future<void> check(String id, Duration ago, {RefreshUpdate? unseen}) =>
          db.refreshDao.recordCheck(
            id,
            checkedAt: now.subtract(ago),
            nextCheckAt: now,
            consecutiveFailures: 0,
            unseenUpdate: unseen,
          );
      await check(older, const Duration(days: 2), unseen: .newChapters);
      await check(newer, const Duration(hours: 1), unseen: .completed);
      await check(deleted, const Duration(minutes: 1), unseen: .newChapters);
      await check(quiet, const Duration(minutes: 2));

      final listed = await db.refreshDao.watchUnseenUpdateFics().first;

      expect(listed.map((e) => e.fic.id), [newer, older]);
      expect(listed.map((e) => e.update), [RefreshUpdate.completed, RefreshUpdate.newChapters]);
      expect(listed.first.fic.title, isNotEmpty);

      await db.refreshDao.clearUnseenUpdates([newer, older]);
      expect(await db.refreshDao.watchUnseenUpdateFics().first, isEmpty);
    });
  });

  test('migrates a v4 database to v5 and keeps existing fics', () async {
    final dir = await Directory.systemTemp.createTemp('ficshelf_migration');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/ficshelf.db');
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

    final v4 = Database(NativeDatabase(file));
    final fic = await v4.ficsDao.createFic(
      createTestFicsCompanion(status: .ongoing, source: const Value('https://example.com/1')),
    );
    await v4.customStatement('DROP TABLE fic_refresh_states');
    await v4.customStatement('ALTER TABLE fics DROP COLUMN pairings');
    await v4.customStatement('PRAGMA user_version = 4');
    await v4.close();

    final v5 = Database(NativeDatabase(file));
    addTearDown(v5.close);
    await v5.refreshDao.recordCheck(
      fic.id,
      checkedAt: DateTime.utc(2026),
      nextCheckAt: DateTime.utc(2026),
      consecutiveFailures: 0,
    );

    expect((await v5.refreshDao.dueOngoingFics(DateTime.utc(2026))).single.fic.id, fic.id);
  });
}
