import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/domain/sync_reconciler.dart';
import 'package:flutter_test/flutter_test.dart';

MilestoneUnlock unlock(String id, DateTime unlockedAt, {DateTime? seenAt, DateTime? modifiedAt}) =>
    MilestoneUnlock(
      milestoneId: id,
      unlockedAt: unlockedAt,
      seenAt: seenAt,
      modifiedAt: modifiedAt ?? seenAt ?? unlockedAt,
    );

void main() {
  const reconciler = SyncReconciler();
  final jan = DateTime.utc(2024);
  final feb = DateTime.utc(2024, 2);
  final mar = DateTime.utc(2024, 3);

  group('SyncReconciler.mergeUnlocks', () {
    test('keeps the earliest unlockedAt, the earliest seenAt and the latest modifiedAt', () {
      final plan = reconciler.mergeUnlocks(
        [unlock('a', mar, seenAt: mar)],
        [unlock('a', feb, seenAt: feb, modifiedAt: jan)],
      );

      final merged = plan.winners['a']!;
      expect(merged.unlockedAt, feb);
      expect(merged.seenAt, feb);
      expect(merged.modifiedAt, mar);
    });

    test('takes the only seenAt when one side has not seen the unlock', () {
      final plan = reconciler.mergeUnlocks([unlock('a', jan)], [unlock('a', jan, seenAt: feb)]);

      expect(plan.winners['a']!.seenAt, feb);
      expect(plan.pushLocal, isEmpty);
      expect(plan.applyRemote.single.seenAt, feb);
    });

    test('pushes local-only rows and applies remote-only rows', () {
      final plan = reconciler.mergeUnlocks([unlock('local', jan)], [unlock('remote', feb)]);

      expect(plan.pushLocal.map((u) => u.milestoneId), ['local']);
      expect(plan.applyRemote.map((u) => u.milestoneId), ['remote']);
      expect(plan.winners.keys, unorderedEquals(['local', 'remote']));
      expect(plan.changeCount, 2);
    });

    test('pushes and applies a row that both sides need to change', () {
      final plan = reconciler.mergeUnlocks([unlock('a', jan)], [unlock('a', feb, seenAt: feb)]);

      expect(plan.pushLocal.single.unlockedAt, jan);
      expect(plan.applyRemote.single.seenAt, feb);
    });

    test('does nothing for identical rows', () {
      final plan = reconciler.mergeUnlocks(
        [unlock('a', jan, seenAt: feb)],
        [unlock('a', jan, seenAt: feb)],
      );

      expect(plan.changeCount, 0);
    });
  });
}
