import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/milestones_dao.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/features/milestones/catalog/catalog.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

typedef DashboardControllerState = ({
  List<Fic> currentlyReading,
  String discoveryCategory,
  List<Fic> discoveryItems,
  bool discoveryLoading,
  List<Milestone> milestones,
  List<UnseenUpdateFic> ficUpdates,
  RefreshCallback onRefresh,
  VoidCallback onViewAllReading,
  ValueChanged<String?> onDiscoveryCategoryChanged,
  VoidCallback onDiscoverySeeAll,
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
  final errorReporter = getIt<ErrorReporter>();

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

  final discoveryCategory = category ?? 'latest';
  final finishedSnapshot = useStream(useMemoized(() => db.queryRecentlyFinished(5).watch()));
  final latestSnapshot = useStream(useMemoized(() => db.queryLatestUnread(5).watch()));

  void useReportStreamError(AsyncSnapshot<Object?> snapshot, String message) {
    useEffect(() {
      if (snapshot.hasError) {
        errorReporter.handle(
          snapshot.error,
          snapshot.stackTrace,
          context: context,
          message: message,
        );
      }
      return null;
    }, [snapshot.hasError]);
  }

  useReportStreamError(finishedSnapshot, 'Error loading recently finished fics');
  useReportStreamError(latestSnapshot, 'Error loading latest fics');

  final discoveryItems = discoveryCategory == 'finished'
      ? finishedSnapshot.data ?? const <Fic>[]
      : latestSnapshot.data ?? const <Fic>[];
  final discoveryLoading =
      (finishedSnapshot.isLoading && !finishedSnapshot.hasData) ||
      (latestSnapshot.isLoading && !latestSnapshot.hasData);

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

  final onDiscoverySeeAll = useCallback(() {
    final readStatus = discoveryCategory == 'finished'
        ? ReadStatus.finished.value
        : ReadStatus.unread.value;
    context.router.navigate(LibraryRoute(status: readStatus));
  }, [context, discoveryCategory]);

  final onViewAllReading = useCallback(() {
    context.router.navigate(LibraryRoute(status: ReadStatus.reading.value));
  }, [context]);

  final onRefresh = useCallback(db.triggerRefresh, [db]);

  return (
    currentlyReading: currentlyReading,
    discoveryCategory: discoveryCategory,
    discoveryItems: discoveryItems,
    discoveryLoading: discoveryLoading,
    milestones: milestones,
    ficUpdates: ficUpdates,
    onRefresh: onRefresh,
    onViewAllReading: onViewAllReading,
    onDiscoveryCategoryChanged: onDiscoveryCategoryChanged,
    onDiscoverySeeAll: onDiscoverySeeAll,
    onDismissMilestone: onDismissMilestone,
    onDismissAllMilestones: onDismissAllMilestones,
    onMarkUpdatesSeen: refreshDao.clearUnseenUpdates,
    onOpenFic: onOpenFic,
  );
}
