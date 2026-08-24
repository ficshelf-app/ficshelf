import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/milestones/milestone_service.dart';
import 'package:ficshelf/injector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

typedef MilestonesControllerState = ({
  AsyncSnapshot<MilestoneStats?> statsSnapshot,
  int unlockedCount,
  int newCount,
  int lockedCount,
  Set<String> seenIds,
  RefreshCallback onRefresh,
});

MilestonesControllerState useMilestonesController() {
  final db = getIt<FicsDao>();
  final milestoneService = useMemoized(() => getIt<MilestoneService>());

  final statsSnapshot = useStream(useMemoized(() => db.queryMilestoneStats().watchSingleOrNull()));
  final stats = statsSnapshot.data;

  final unlockedCount = useMemoized(
    () =>
        stats == null ? 0 : kAllMilestones.where((milestone) => milestone.isUnlocked(stats)).length,
    [stats],
  );
  final newCount = useMemoized(
    () => stats == null
        ? 0
        : kAllMilestones
              .where(
                (milestone) =>
                    milestone.isUnlocked(stats) && !milestoneService.isSeen(milestone.id),
              )
              .length,
    [stats],
  );
  final lockedCount = kAllMilestones.length - unlockedCount;

  final seenIds = useMemoized(
    () => kAllMilestones
        .where((milestone) => milestoneService.isSeen(milestone.id))
        .map((milestone) => milestone.id)
        .toSet(),
    [stats],
  );

  final onRefresh = useCallback(() => db.triggerRefresh(), [db]);

  return (
    statsSnapshot: statsSnapshot,
    unlockedCount: unlockedCount,
    newCount: newCount,
    lockedCount: lockedCount,
    seenIds: seenIds,
    onRefresh: onRefresh,
  );
}
