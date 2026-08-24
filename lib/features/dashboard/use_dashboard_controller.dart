import 'package:ficshelf/core/database/database.dart';
import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:ficshelf/core/utils/date_preset.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/domain/date_filter_sheet.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/milestones/milestone_service.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

typedef DashboardControllerState = ({
  List<Fic> currentlyReading,
  String dateFilterLabel,
  String? periodDescription,
  DateTime? previousStartDate,
  DateTime? previousEndDate,
  String discoveryCategory,
  List<Fic> discoveryItems,
  bool discoveryLoading,
  AsyncSnapshot<int?> ficsReadSnapshot,
  AsyncSnapshot<int?> ficsReadPreviousSnapshot,
  AsyncSnapshot<int?> authorsReadSnapshot,
  AsyncSnapshot<int?> authorsReadPreviousSnapshot,
  AsyncSnapshot<int?> wordsReadSnapshot,
  AsyncSnapshot<int?> wordsReadPreviousSnapshot,
  Milestone? activeMilestone,
  bool hasMultipleMilestones,
  bool isUnlocked,
  RefreshCallback onRefresh,
  Future<void> Function() onOpenDateFilter,
  VoidCallback onViewAllReading,
  ValueChanged<String?> onDiscoveryCategoryChanged,
  VoidCallback onDiscoverySeeAll,
  Future<void> Function(String id) onDismissMilestone,
  Future<void> Function() onDismissAllMilestones,
});

DashboardControllerState useDashboardController({
  DateTime? start,
  DateTime? end,
  String? preset,
  String? category,
}) {
  final context = useContext();
  final db = getIt<FicsDao>();
  final milestoneService = useMemoized(() => getIt<MilestoneService>());
  final errorReporter = getIt<ErrorReporter>();

  final datePreset = preset ?? 'month';
  final startDate = start ?? startDateForPreset(datePreset);
  final endDate = end ?? endDateForPreset(datePreset);
  final previousStartDate = useMemoized(() => previousStartDateForPreset(datePreset), [datePreset]);
  final previousEndDate = useMemoized(() => previousEndDateForPreset(datePreset), [datePreset]);

  final dateFilterLabel = useMemoized(
    () => datePreset == 'custom'
        ? "${DateFormat.yMd().format(startDate)} - ${DateFormat.yMd().format(endDate)}"
        : labelForPreset(datePreset),
    [datePreset],
  );
  final periodDescription = labelForPresetPrevious(datePreset);

  final openDateFilter = useCallback(() async {
    final result = await showModalBottomSheet<Map<String, dynamic>?>(
      useSafeArea: true,
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      builder: (dialogContext) => DateFilterSheet(
        initialStartDate: startDate,
        initialEndDate: endDate,
        initialPreset: datePreset,
      ),
    );

    if (result == null || !context.mounted) return;

    final newPreset = (result['preset'] ?? 'month') as String;
    final newStart = result['startDate'] as DateTime?;
    final newEnd = result['endDate'] as DateTime?;

    context.router.navigate(
      newPreset == 'month'
          ? DashboardRoute(category: category)
          : DashboardRoute(start: newStart, end: newEnd, preset: newPreset, category: category),
    );
  }, [startDate, endDate, datePreset, category]);

  final currentlyReadingSnapshot = useStream(
    useMemoized(() => db.queryCurrentlyReading(6).watch()),
    initialData: const <Fic>[],
  );
  final currentlyReading = currentlyReadingSnapshot.data ?? const <Fic>[];

  final milestoneStatsSnapshot = useStream(
    useMemoized(() => db.queryMilestoneStats().watchSingleOrNull()),
  );

  final pendingMilestoneIds = useState<List<String>>([]);
  useEffect(() {
    final stats = milestoneStatsSnapshot.data;
    if (stats == null) return null;

    final existingIds = pendingMilestoneIds.value.toSet();
    final nextIds = milestoneService
        .checkUnlocked(stats)
        .where((id) => existingIds.add(id))
        .toList();

    if (nextIds.isNotEmpty) {
      pendingMilestoneIds.value = [...pendingMilestoneIds.value, ...nextIds];
    }

    return null;
  }, [milestoneStatsSnapshot.data]);

  final activeMilestoneId = pendingMilestoneIds.value.isEmpty
      ? null
      : pendingMilestoneIds.value.first;
  final hasMultipleMilestones = pendingMilestoneIds.value.length > 1;
  final activeMilestone = activeMilestoneId == null
      ? null
      : kAllMilestones.firstWhere((milestone) => milestone.id == activeMilestoneId);

  final onDismissMilestone = useCallback((String id) async {
    await milestoneService.markSeen(id);
    pendingMilestoneIds.value = pendingMilestoneIds.value.where((mid) => mid != id).toList();
  }, [milestoneService]);

  final onDismissAllMilestones = useCallback(() async {
    final milestoneIds = pendingMilestoneIds.value;
    if (milestoneIds.isEmpty) return;
    await milestoneService.markSeenAll(milestoneIds);
    pendingMilestoneIds.value = [];
  }, [milestoneService]);

  final discoveryCategory = category ?? 'latest';
  final finishedSnapshot = useStream(useMemoized(() => db.queryRecentlyFinished(5).watch()));
  final latestSnapshot = useStream(useMemoized(() => db.queryLatestUnread(5).watch()));

  useEffect(() {
    if (finishedSnapshot.hasError) {
      errorReporter.handle(
        finishedSnapshot.error,
        finishedSnapshot.stackTrace,
        context: context,
        message: 'Error loading recently finished fics',
      );
    }
    return null;
  }, [finishedSnapshot.hasError]);
  useEffect(() {
    if (latestSnapshot.hasError) {
      errorReporter.handle(
        latestSnapshot.error,
        latestSnapshot.stackTrace,
        context: context,
        message: 'Error loading latest fics',
      );
    }
    return null;
  }, [latestSnapshot.hasError]);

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

  final ficsReadSnapshot = useStream(
    useMemoized(
      () => db.queryReadCount(startDate: startDate, endDate: endDate).watchSingleOrNull(),
      [startDate, endDate],
    ),
  );
  final ficsReadPreviousSnapshot = useStream(
    useMemoized(
      () => db
          .queryReadCount(startDate: previousStartDate, endDate: previousEndDate)
          .watchSingleOrNull(),
      [previousStartDate, previousEndDate],
    ),
  );
  final authorsReadSnapshot = useStream(
    useMemoized(
      () => db.queryUniqueAuthorCount(startDate: startDate, endDate: endDate).watchSingleOrNull(),
      [startDate, endDate],
    ),
  );
  final authorsReadPreviousSnapshot = useStream(
    useMemoized(
      () => db
          .queryUniqueAuthorCount(startDate: previousStartDate, endDate: previousEndDate)
          .watchSingleOrNull(),
      [previousStartDate, previousEndDate],
    ),
  );
  final wordsReadSnapshot = useStream(
    useMemoized(
      () => db.queryWordsRead(startDate: startDate, endDate: endDate).watchSingleOrNull(),
      [startDate, endDate],
    ),
  );
  final wordsReadPreviousSnapshot = useStream(
    useMemoized(
      () => db
          .queryWordsRead(startDate: previousStartDate, endDate: previousEndDate)
          .watchSingleOrNull(),
      [previousStartDate, previousEndDate],
    ),
  );

  final settings = useMemoized(() => getIt<Settings>());
  final isUnlocked = useValueListenable(settings.isUnlocked);

  final onRefresh = useCallback(() => db.triggerRefresh(), [db]);

  return (
    currentlyReading: currentlyReading,
    dateFilterLabel: dateFilterLabel,
    periodDescription: periodDescription,
    previousStartDate: previousStartDate,
    previousEndDate: previousEndDate,
    discoveryCategory: discoveryCategory,
    discoveryItems: discoveryItems,
    discoveryLoading: discoveryLoading,
    ficsReadSnapshot: ficsReadSnapshot,
    ficsReadPreviousSnapshot: ficsReadPreviousSnapshot,
    authorsReadSnapshot: authorsReadSnapshot,
    authorsReadPreviousSnapshot: authorsReadPreviousSnapshot,
    wordsReadSnapshot: wordsReadSnapshot,
    wordsReadPreviousSnapshot: wordsReadPreviousSnapshot,
    activeMilestone: activeMilestone,
    hasMultipleMilestones: hasMultipleMilestones,
    isUnlocked: isUnlocked,
    onRefresh: onRefresh,
    onOpenDateFilter: openDateFilter,
    onViewAllReading: onViewAllReading,
    onDiscoveryCategoryChanged: onDiscoveryCategoryChanged,
    onDiscoverySeeAll: onDiscoverySeeAll,
    onDismissMilestone: onDismissMilestone,
    onDismissAllMilestones: onDismissAllMilestones,
  );
}
