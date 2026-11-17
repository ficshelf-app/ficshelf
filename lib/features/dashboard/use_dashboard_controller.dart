import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/milestones_dao.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/features/milestones/catalog/catalog.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

typedef DashboardControllerState = ({
  List<Fic> currentlyReading,
  String discoveryCategory,
  List<Milestone> milestones,
  List<UnseenUpdateFic> ficUpdates,
  RefreshCallback onRefresh,
  VoidCallback onViewAllReading,
  ValueChanged<String?> onDiscoveryCategoryChanged,
  Future<void> Function(String id) onDismissMilestone,
  Future<void> Function() onDismissAllMilestones,
  Future<void> Function(Iterable<String> ficIds) onMarkUpdatesSeen,
  void Function(String ficId) onOpenFic,
});

DashboardControllerState useDashboardController({
  DateTime? start,
  DateTime? end,
  String? preset,
  String? category,
}) {
  final context = useContext();
  final db = getIt<FicsDao>();
  final milestonesDao = getIt<MilestonesDao>();
  final refreshDao = getIt<RefreshDao>();

  final currentlyReadingSnapshot = useStream(
    useMemoized(() => db.queryCurrentlyReading(6).watch()),
    initialData: const <Fic>[],
  );
  final currentlyReading = currentlyReadingSnapshot.data ?? const <Fic>[];

  final unlocksSnapshot = useStream(useMemoized(() => milestonesDao.queryUnlocks().watch()));
  final milestones = useMemoized(
    () => [
      for (final unlock in unlocksSnapshot.data ?? <MilestoneUnlock>[])
        if (unlock.seenAt == null) ?kMilestonesById[unlock.milestoneId],
    ],
    [unlocksSnapshot.data],
  );

  final onDismissMilestone = useCallback((String id) => milestonesDao.markSeen([id]), [
    milestonesDao,
  ]);

  final onDismissAllMilestones = useCallback(
    () => milestonesDao.markSeen([for (final milestone in milestones) milestone.id]),
    [milestonesDao, milestones],
  );

  final ficUpdatesSnapshot = useStream(useMemoized(refreshDao.watchUnseenUpdateFics));
  final ficUpdates = ficUpdatesSnapshot.data ?? const <UnseenUpdateFic>[];

  final onOpenFic = useCallback((String ficId) => context.router.push(DetailsRoute(ficId: ficId)), [
    context,
  ]);

  final onDiscoveryCategoryChanged = useCallback((String? value) {
    context.router.navigate(
      DashboardRoute(
        start: start,
        end: end,
        preset: preset,
        category: value == 'finished' ? 'finished' : null,
      ),
    );
  }, [context, start, end, preset]);

  final onViewAllReading = useCallback(() {
    context.router.navigate(LibraryRoute(status: ReadStatus.reading.value));
  }, [context]);

  final onRefresh = useCallback(db.triggerRefresh, [db]);

  return (
    currentlyReading: currentlyReading,
    discoveryCategory: category ?? 'latest',
    milestones: milestones,
    ficUpdates: ficUpdates,
    onRefresh: onRefresh,
    onViewAllReading: onViewAllReading,
    onDiscoveryCategoryChanged: onDiscoveryCategoryChanged,
    onDismissMilestone: onDismissMilestone,
    onDismissAllMilestones: onDismissAllMilestones,
    onMarkUpdatesSeen: refreshDao.clearUnseenUpdates,
    onOpenFic: onOpenFic,
  );
}
