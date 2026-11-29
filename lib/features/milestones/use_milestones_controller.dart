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
  bool hasError,
  Object? error,
  Map<String, MilestoneUnlock> unlocks,
  MilestoneStats? stats,
  int newCount,
  RefreshCallback onRefresh,
  VoidCallback onRetry,
});

MilestonesControllerState useMilestonesController() {
  final db = getIt<FicsDao>();
  final milestonesDao = getIt<MilestonesDao>();
  final errorReporter = getIt<ErrorReporter>();

  final attempt = useState(0);
  final unlocksSnapshot = useStream(
    useMemoized(() => milestonesDao.queryUnlocks().watch(), [attempt.value]),
  );
  final statsSnapshot = useStream(
    useMemoized(() => db.queryMilestoneStats().watchSingleOrNull(), [attempt.value]),
  );
  final onRetry = useCallback(() => attempt.value++, [attempt]);
  final error = unlocksSnapshot.error ?? statsSnapshot.error;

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
  final isLoading = !unlocksSnapshot.hasData || !statsSnapshot.hasData;
  final latestUnseenIds = useRef(const <String>[])
    ..value = error == null && !isLoading ? unseenIds : const [];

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
    isLoading: isLoading,
    hasError: error != null,
    error: error,
    unlocks: unlocks,
    stats: statsSnapshot.data,
    newCount: unseenIds.length,
    onRefresh: onRefresh,
    onRetry: onRetry,
  );
}
