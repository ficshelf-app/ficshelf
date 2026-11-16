import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/milestones_table.dart';
import 'package:injectable/injectable.dart';

part 'milestones_dao.g.dart';

@singleton
@DriftAccessor(tables: [MilestoneUnlocks])
class MilestonesDao extends DatabaseAccessor<Database> with _$MilestonesDaoMixin {
  new(super.attachedDatabase);

  Stream<List<MilestoneUnlock>> watchUnlocks() {
    return (select(
          milestoneUnlocks,
        )..orderBy([(t) => OrderingTerm.asc(t.unlockedAt), (t) => OrderingTerm.asc(t.milestoneId)]))
        .watch();
  }

  Future<void> insertUnlocks(Iterable<String> ids, DateTime at) {
    return batch((batch) {
      batch.insertAll(milestoneUnlocks, [
        for (final id in ids)
          MilestoneUnlockCompanion.insert(milestoneId: id, unlockedAt: at, modifiedAt: at),
      ], mode: .insertOrIgnore);
    });
  }

  Future<void> markSeen(Iterable<String> ids) {
    final now = DateTime.now().toUtc();
    return (update(milestoneUnlocks)..where((t) => t.milestoneId.isIn(ids) & t.seenAt.isNull()))
        .write(MilestoneUnlockCompanion(seenAt: Value(now), modifiedAt: Value(now)));
  }
}
