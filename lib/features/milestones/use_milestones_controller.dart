import 'dart:async';

import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/milestones_dao.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/features/milestones/catalog/catalog.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/milestones/milestone_stats_query.dart';
import 'package:ficshelf/features/refresh/pull_to_sync.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

typedef MilestonesControllerState = ({
  bool isLoading,
  Map<String, MilestoneUnlock> unlocks,
  MilestoneStats? stats,
  int newCount,
  RefreshCallback onRefresh,
});

MilestonesControllerState useMilestonesController() {
  final db = getIt<FicsDao>();
  final milestonesDao = getIt<MilestonesDao>();
  final errorReporter = getIt<ErrorReporter>();

  final unlocksSnapshot = useStream(useMemoized(() => milestonesDao.queryUnlocks().watch()));
  final statsSnapshot = useStream(useMemoized(() => db.queryMilestoneStats().watchSingleOrNull()));

  final unlocks = useMemoized(
    () => {
      for (final unlock in unlocksSnapshot.data ?? <MilestoneUnlock>[])
        if (kMilestonesById.containsKey(unlock.milestoneId)) unlock.milestoneId: unlock,
    },
    [unlocksSnapshot.data],
  );
  final unseenIds = [
    for (final unlock in unlocks.values)
      if (unlock.seenAt == null) unlock.milestoneId,
  ];
  final latestUnseenIds = useRef(unseenIds)..value = unseenIds;

  useEffect(
    () => () {
      final ids = latestUnseenIds.value;
      if (ids.isNotEmpty) {
        unawaited(milestonesDao.markSeen(ids).catchError(errorReporter.log));
      }
    },
    [milestonesDao],
  );

  final context = useContext();
  final onRefresh = useCallback(() => pullToSync(context), [context]);

  return (
    isLoading:
        unlocksSnapshot.connectionState == .waiting || statsSnapshot.connectionState == .waiting,
    unlocks: unlocks,
    stats: statsSnapshot.data,
    newCount: unseenIds.length,
    onRefresh: onRefresh,
  );
}
