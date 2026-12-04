import 'dart:convert';

import 'package:drift/drift.dart' show DataClass, Value, ValueSerializer;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/domain/sync_reconciler.dart';
import 'package:ficshelf/services/sync_remote.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_harness.dart';

MilestoneUnlock unlock(String id, DateTime unlockedAt, {DateTime? seenAt, DateTime? modifiedAt}) =>
    MilestoneUnlock(
      milestoneId: id,
      unlockedAt: unlockedAt,
      seenAt: seenAt,
      modifiedAt: modifiedAt ?? seenAt ?? unlockedAt,
    );

void main() {
  final jan = DateTime.utc(2024);
  final feb = DateTime.utc(2024, 2);
  final mar = DateTime.utc(2024, 3);

  group('synced row equality', () {
    test('every row read from drift equals the same row parsed from the remote', () async {
      final db = createInMemoryDatabase();
      addTearDown(db.close);
      final at = DateTime.utc(2024, 5, 6, 7, 8, 9);
      await db.ficsDao
          .into(db.ficsDao.fics)
          .insert(
            createTestFic(
              id: 'f',
              source: 'https://example.com/1',
              createdAt: at,
              updatedAt: at,
              finishedAt: at,
              addedAt: at,
              modifiedAt: at,
            ).toCompanion(true),
          );
      await db.shelvesDao.createShelf(createTestShelfCompanion(id: const Value('s')));
      await db.shelvesDao.assignFicToShelf('f', 's');
      await db.milestonesDao.insertUnlocks(['fics_1'], at);
      await db
          .into(db.purgedFics)
          .insert(PurgedFicCompanion.insert(ficId: 'p', purgedAt: Value(at)));

      void roundTrips<T extends DataClass>(
        List<T> rows,
        T Function(Map<String, dynamic> json, {ValueSerializer? serializer}) fromJson,
      ) {
        expect(rows, isNotEmpty);
        for (final row in rows) {
          final json = jsonDecode(jsonEncode(remoteRow(row, 'user'))) as Map<String, dynamic>;
          expect(fromJson(json, serializer: remoteJson), row);
        }
      }

      roundTrips(await db.ficsDao.getAllFicsForSync(), Fic.fromJson);
      roundTrips(await db.shelvesDao.getAllShelvesForSync(), Shelf.fromJson);
      roundTrips(await db.shelvesDao.getAllFicShelvesForSync(), FicShelf.fromJson);
      roundTrips(await db.milestonesDao.queryUnlocks().get(), MilestoneUnlock.fromJson);
      roundTrips(await db.ficsDao.getAllPurgesForSync(), PurgedFic.fromJson);
    });
  });

  group('SyncReconciler.mergeUnlocks', () {
    test('keeps the earliest unlockedAt, the earliest seenAt and the latest modifiedAt', () {
      final plan = SyncReconciler.mergeUnlocks(
        [unlock('a', mar, seenAt: mar)],
        [unlock('a', feb, seenAt: feb, modifiedAt: jan)],
      );

      final merged = plan.winners['a']!;
      expect(merged.unlockedAt, feb);
      expect(merged.seenAt, feb);
      expect(merged.modifiedAt, mar);
    });

    test('takes the only seenAt when one side has not seen the unlock', () {
      final plan = SyncReconciler.mergeUnlocks([unlock('a', jan)], [unlock('a', jan, seenAt: feb)]);

      expect(plan.winners['a']!.seenAt, feb);
      expect(plan.pushLocal, isEmpty);
      expect(plan.applyRemote.single.seenAt, feb);
    });

    test('pushes local-only rows and applies remote-only rows', () {
      final plan = SyncReconciler.mergeUnlocks([unlock('local', jan)], [unlock('remote', feb)]);

      expect(plan.pushLocal.map((u) => u.milestoneId), ['local']);
      expect(plan.applyRemote.map((u) => u.milestoneId), ['remote']);
      expect(plan.winners.keys, unorderedEquals(['local', 'remote']));
      expect(plan.changeCount, 2);
    });

    test('pushes and applies a row that both sides need to change', () {
      final plan = SyncReconciler.mergeUnlocks([unlock('a', jan)], [unlock('a', feb, seenAt: feb)]);

      expect(plan.pushLocal.single.unlockedAt, jan);
      expect(plan.applyRemote.single.seenAt, feb);
    });

    test('does nothing for identical rows', () {
      final plan = SyncReconciler.mergeUnlocks(
        [unlock('a', jan, seenAt: feb)],
        [unlock('a', jan, seenAt: feb)],
      );

      expect(plan.changeCount, 0);
    });
  });
}
