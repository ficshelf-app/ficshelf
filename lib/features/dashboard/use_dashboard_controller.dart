import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:drift/drift.dart' show Selectable;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/milestones_dao.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:ficshelf/core/utils/date_preset.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/domain/date_filter_sheet.dart';
import 'package:ficshelf/features/dashboard/dashboard_notice.dart';
import 'package:ficshelf/features/milestones/catalog/catalog.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

typedef DashboardControllerState = ({
  List<Fic> currentlyReading,
  String dateFilterLabel,
  String? periodDescription,
  String discoveryCategory,
  List<Fic> discoveryItems,
  bool discoveryLoading,
  AsyncSnapshot<int?> ficsReadSnapshot,
  AsyncSnapshot<int?> ficsReadPreviousSnapshot,
  AsyncSnapshot<int?> authorsReadSnapshot,
  AsyncSnapshot<int?> authorsReadPreviousSnapshot,
  AsyncSnapshot<int?> wordsReadSnapshot,
  AsyncSnapshot<int?> wordsReadPreviousSnapshot,
  List<DashboardNotice> notices,
  bool isUnlocked,
  RefreshCallback onRefresh,
  Future<void> Function() onOpenDateFilter,
  VoidCallback onViewAllReading,
  ValueChanged<String?> onDiscoveryCategoryChanged,
  VoidCallback onDiscoverySeeAll,
  Future<void> Function(DashboardNotice notice) onDismissNotice,
  Future<void> Function() onDismissAllNotices,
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

  final datePreset = preset ?? 'month';
  final startDate = start ?? startDateForPreset(datePreset);
  final endDate = end ?? endDateForPreset(datePreset);
  final previousStartDate = useMemoized(() => previousStartDateForPreset(datePreset), [datePreset]);
  final previousEndDate = useMemoized(() => previousEndDateForPreset(datePreset), [datePreset]);

  final dateFilterLabel = useMemoized(
    () => datePreset == 'custom'
        ? '${DateFormat.yMd().format(startDate)} - ${DateFormat.yMd().format(endDate)}'
        : labelForPreset(datePreset),
    [datePreset],
  );
  final periodDescription = labelForPresetPrevious(datePreset);

  final openDateFilter = useCallback(() async {
    final result = await DateFilterSheet.show(
      context: context,
      initialStartDate: startDate,
      initialEndDate: endDate,
      initialPreset: datePreset,
    );

    if (result == null || !context.mounted) return;

    final (:preset, startDate: newStart, endDate: newEnd) = result;

    unawaited(
      context.router.navigate(
        preset == 'month'
            ? DashboardRoute(category: category)
            : DashboardRoute(start: newStart, end: newEnd, preset: preset, category: category),
      ),
    );
  }, [startDate, endDate, datePreset, category]);

  final currentlyReadingSnapshot = useStream(
    useMemoized(() => db.queryCurrentlyReading(6).watch()),
    initialData: const <Fic>[],
  );
  final currentlyReading = currentlyReadingSnapshot.data ?? const <Fic>[];

  final unlocksSnapshot = useStream(useMemoized(() => milestonesDao.queryUnlocks().watch()));
  final updatesSnapshot = useStream(useMemoized(refreshDao.watchUnseenUpdateFics));
  final notices = useMemoized(
    () => <DashboardNotice>[
      for (final unlock in unlocksSnapshot.data ?? <MilestoneUnlock>[])
        if (kMilestonesById[unlock.milestoneId] case final milestone? when unlock.seenAt == null)
          MilestoneNotice(milestone),
      for (final (:fic, :update) in updatesSnapshot.data ?? const <UnseenUpdateFic>[])
        FicUpdateNotice(fic, update),
    ],
    [unlocksSnapshot.data, updatesSnapshot.data],
  );

  final onDismissNotice = useCallback(
    (DashboardNotice notice) => switch (notice) {
      MilestoneNotice(:final milestone) => milestonesDao.markSeen([milestone.id]),
      FicUpdateNotice(:final fic) => refreshDao.clearUnseenUpdate(fic.id),
    },
    [milestonesDao, refreshDao],
  );

  final onDismissAllNotices = useCallback(() async {
    await Future.wait<void>([
      milestonesDao.markSeen([
        for (final notice in notices)
          if (notice case MilestoneNotice(:final milestone)) milestone.id,
      ]),
      refreshDao.clearUnseenUpdates([
        for (final notice in notices)
          if (notice case FicUpdateNotice(:final fic)) fic.id,
      ]),
    ]);
  }, [milestonesDao, refreshDao, notices]);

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

  AsyncSnapshot<int?> useStat(
    Selectable<int> Function({DateTime? startDate, DateTime? endDate}) query,
    DateTime? from,
    DateTime? to,
  ) => useStream(
    useMemoized(() => query(startDate: from, endDate: to).watchSingleOrNull(), [from, to]),
  );

  final ficsReadSnapshot = useStat(db.queryReadCount, startDate, endDate);
  final ficsReadPreviousSnapshot = useStat(db.queryReadCount, previousStartDate, previousEndDate);
  final authorsReadSnapshot = useStat(db.queryUniqueAuthorCount, startDate, endDate);
  final authorsReadPreviousSnapshot = useStat(
    db.queryUniqueAuthorCount,
    previousStartDate,
    previousEndDate,
  );
  final wordsReadSnapshot = useStat(db.queryWordsRead, startDate, endDate);
  final wordsReadPreviousSnapshot = useStat(db.queryWordsRead, previousStartDate, previousEndDate);

  final settings = useMemoized(() => getIt<Settings>());
  final isUnlocked = useValueListenable(settings.isUnlocked);

  final onRefresh = useCallback(db.triggerRefresh, [db]);

  return (
    currentlyReading: currentlyReading,
    dateFilterLabel: dateFilterLabel,
    periodDescription: periodDescription,
    discoveryCategory: discoveryCategory,
    discoveryItems: discoveryItems,
    discoveryLoading: discoveryLoading,
    ficsReadSnapshot: ficsReadSnapshot,
    ficsReadPreviousSnapshot: ficsReadPreviousSnapshot,
    authorsReadSnapshot: authorsReadSnapshot,
    authorsReadPreviousSnapshot: authorsReadPreviousSnapshot,
    wordsReadSnapshot: wordsReadSnapshot,
    wordsReadPreviousSnapshot: wordsReadPreviousSnapshot,
    notices: notices,
    isUnlocked: isUnlocked,
    onRefresh: onRefresh,
    onOpenDateFilter: openDateFilter,
    onViewAllReading: onViewAllReading,
    onDiscoveryCategoryChanged: onDiscoveryCategoryChanged,
    onDiscoverySeeAll: onDiscoverySeeAll,
    onDismissNotice: onDismissNotice,
    onDismissAllNotices: onDismissAllNotices,
    onOpenFic: onOpenFic,
  );
}
