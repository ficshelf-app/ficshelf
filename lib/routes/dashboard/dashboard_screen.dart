import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/models/milestone.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/routes/dashboard/components/stats/aggregate_stat_card.dart';
import 'package:ficshelf/routes/dashboard/components/dashboard_category_toggle.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/routes/dashboard/components/discovery_section.dart';
import 'package:ficshelf/routes/dashboard/components/milestone_banner.dart';
import 'package:ficshelf/routes/dashboard/components/quick_update_section.dart';
import 'package:ficshelf/components/date_filter_sheet.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/milestone_service.dart';
import 'package:ficshelf/utils/date_preset.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

@RoutePage()
class DashboardScreen extends HookWidget {
  final DateTime? start;
  final DateTime? end;
  final String? preset;
  final String? category;

  const DashboardScreen({
    super.key,
    @QueryParam('start') this.start,
    @QueryParam('end') this.end,
    @QueryParam('preset') this.preset,
    @QueryParam('category') this.category,
  });

  String get datePreset => preset ?? 'month';
  DateTime get startDate => start ?? startDateForPreset(datePreset);
  DateTime get endDate => end ?? endDateForPreset(datePreset);

  String get discoveryCategory => category ?? 'latest';

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();
    final milestoneService = useMemoized(() => getIt<MilestoneService>());

    final previousStartDate = useMemoized(() => previousStartDateForPreset(datePreset), [
      datePreset,
    ]);
    final previousEndDate = useMemoized(() => previousEndDateForPreset(datePreset), [datePreset]);

    final dateFilterLabel = useMemoized(
      () => datePreset == 'custom'
          ? "${DateFormat.yMd().format(startDate)} - ${DateFormat.yMd().format(endDate)}"
          : labelForPreset(datePreset),
      [datePreset],
    );

    final openDateFilter = useCallback(() async {
      final result = await showModalBottomSheet<Map<String, dynamic>?>(
        useSafeArea: true,
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        builder: (BuildContext dialogContext) {
          return DateFilterSheet(
            initialStartDate: startDate,
            initialEndDate: endDate,
            initialPreset: datePreset,
          );
        },
      );

      if (result != null) {
        final newPreset = (result['preset'] ?? 'month') as String;
        final newStart = result['startDate'] as DateTime?;
        final newEnd = result['endDate'] as DateTime?;

        if (!context.mounted) return;

        context.router.navigate(
          newPreset == 'month'
              ? DashboardRoute(category: category)
              : DashboardRoute(start: newStart, end: newEnd, preset: newPreset, category: category),
        );
      }
    }, [startDate, endDate, datePreset, category]);

    final currentlyReadingSnapshot = useStream(
      useMemoized(() => db.queryCurrentlyReading(6).watch()),
      initialData: const [],
    );
    final currentlyReading = currentlyReadingSnapshot.data ?? const [];

    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: const Text('Dashboard')),
      body: RefreshIndicator(
        onRefresh: db.triggerRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              _DashboardMilestoneSection(db: db, milestoneService: milestoneService),

              // ── Quick Update ──────────────────────────────────────────────
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, -0.08),
                        end: Offset.zero,
                      ).animate(animation),
                      child: SizeTransition(
                        sizeFactor: animation,
                        alignment: Alignment.topCenter,
                        child: child,
                      ),
                    ),
                  );
                },
                child: currentlyReading.isNotEmpty
                    ? AppSection(
                        key: const ValueKey('quick-update-visible'),
                        header: AppSectionHeader(
                          title: "Quick Update",
                          subtitle: "Continue where you left off",
                          action: currentlyReading.length <= 5
                              ? null
                              : ActionChip(
                                  padding: const .symmetric(
                                    horizontal: AppSpacing.sm,
                                    vertical: AppSpacing.xs,
                                  ),
                                  materialTapTargetSize: .shrinkWrap,
                                  label: Text(
                                    "View All",
                                    style: TextStyle(
                                      fontSize: AppTypeScale.compact,
                                      color: context.primary,
                                    ),
                                  ),
                                  onPressed: () => context.router.navigate(
                                    LibraryRoute(status: ReadStatus.reading.value),
                                  ),
                                  visualDensity: .compact,
                                  side: .none,
                                  backgroundColor: context.surface.alphaPercent(59),
                                ),
                        ),
                        child: SizedBox(
                          height: 156,
                          child: LayoutBuilder(
                            builder: (context, constraints) => CarouselView(
                              itemExtent: currentlyReading.length > 1
                                  ? constraints.maxWidth - 20
                                  : constraints.maxWidth - 8,
                              shrinkExtent: currentlyReading.length > 1
                                  ? constraints.maxWidth - 20
                                  : constraints.maxWidth - 8,
                              itemSnapping: true,
                              enableSplash: false,
                              elevation: 0,
                              backgroundColor: Colors.transparent,
                              shape: RoundedRectangleBorder(borderRadius: .circular(AppRadius.lg)),
                              padding: const .all(0),
                              children: [
                                for (final fic in currentlyReading.take(5))
                                  QuickUpdateSection(
                                    key: ValueKey(fic.id),
                                    fic: fic,
                                    flat: true,
                                  ).paddingVertical(AppSpacing.xs),
                              ],
                            ).paddingHorizontal(AppSpacing.xs),
                          ),
                        ),
                      )
                    : const SizedBox(key: ValueKey('quick-update-hidden')),
              ),

              // ── Statistics ────────────────────────────────────────────────
              AppSection(
                header: AppSectionHeader(
                  title: "Statistics",
                  subtitle: "Based on reading activity",
                  action: ActionChip(
                    avatar: const Icon(Icons.calendar_today_outlined, size: 14),
                    label: Text(
                      dateFilterLabel,
                      style: TextStyle(
                        fontSize: AppTypeScale.compact,
                        color: context.primary,
                        overflow: .visible,
                      ),
                    ),
                    onPressed: openDateFilter,
                    visualDensity: .compact,
                    side: .none,
                    backgroundColor: context.surface.alphaPercent(59),
                  ),
                ),
                child: Column(
                  spacing: AppSpacing.xxs,
                  children: [
                    Row(
                      spacing: AppSpacing.xxs,
                      children: [
                        SizedBox(
                          width: (context.width - (AppSpacing.lg + AppSpacing.xxs)) / 2,
                          child: AggregateStatCard(
                            title: 'Fics Read',
                            icon: Icons.menu_book,
                            query: (db, {DateTime? startDate, DateTime? endDate}) =>
                                db.queryReadCount(startDate: startDate, endDate: endDate),
                            startDate: startDate,
                            endDate: endDate,
                            previousStartDate: previousStartDate,
                            previousEndDate: previousEndDate,
                            periodDescription: labelForPresetPrevious(datePreset),
                            isTop: true,
                            isBottom: false,
                            isLeft: true,
                            isRight: false,
                          ),
                        ),
                        SizedBox(
                          width: (context.width - (AppSpacing.lg + AppSpacing.xxs)) / 2,
                          child: AggregateStatCard(
                            title: 'Authors Read',
                            icon: Icons.people,
                            query: (db, {DateTime? startDate, DateTime? endDate}) =>
                                db.queryUniqueAuthorCount(startDate: startDate, endDate: endDate),
                            startDate: startDate,
                            endDate: endDate,
                            previousStartDate: previousStartDate,
                            previousEndDate: previousEndDate,
                            periodDescription: labelForPresetPrevious(datePreset),
                            isTop: true,
                            isBottom: false,
                            isLeft: false,
                            isRight: true,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        SizedBox(
                          width: context.width - AppSpacing.lg,
                          child: AggregateStatCard(
                            title: 'Words Read',
                            icon: Icons.font_download,
                            query: (db, {DateTime? startDate, DateTime? endDate}) =>
                                db.queryWordsRead(startDate: startDate, endDate: endDate),
                            startDate: startDate,
                            endDate: endDate,
                            previousStartDate: previousStartDate,
                            previousEndDate: previousEndDate,
                            periodDescription: labelForPresetPrevious(datePreset),
                            isTop: false,
                            isBottom: true,
                            isLeft: true,
                            isRight: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ).paddingSymmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
              ),

              const SizedBox(height: AppSpacing.sm),

              // ── Discovery ─────────────────────────────────────────────────
              AppSection(
                header: AppSectionHeader(
                  title: "Discovery",
                  subtitle: "See how your library's changed",
                  action: Row(
                    mainAxisSize: .min,
                    children: [
                      DashboardCategoryToggle(
                        label: "Just Added",
                        selected: discoveryCategory == "latest",
                        onTap: () => context.router.navigate(
                          DashboardRoute(start: start, end: end, preset: preset),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      DashboardCategoryToggle(
                        label: "Recently Finished",
                        selected: discoveryCategory == "finished",
                        onTap: () => context.router.navigate(
                          DashboardRoute(
                            start: start,
                            end: end,
                            preset: preset,
                            category: "finished",
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                  ),
                ),
                child: DiscoverySection(
                  category: discoveryCategory,
                  onSeeAll: () {
                    final readStatus = discoveryCategory == "finished"
                        ? ReadStatus.finished.value
                        : ReadStatus.unread.value;
                    context.router.navigate(LibraryRoute(status: readStatus));
                  },
                ).paddingOnly(top: AppSpacing.sm),
              ),
              const SizedBox(height: 120),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardMilestoneSection extends HookWidget {
  final FicsDao db;
  final MilestoneService milestoneService;

  const _DashboardMilestoneSection({required this.db, required this.milestoneService});

  @override
  Widget build(BuildContext context) {
    final stats = useStream(useMemoized(() => db.queryMilestoneStats().watchSingleOrNull())).data;
    final pendingMilestoneIds = useState<List<String>>([]);

    useEffect(() {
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
    }, [stats]);

    final activeMilestoneId = pendingMilestoneIds.value.isEmpty
        ? null
        : pendingMilestoneIds.value.first;
    final hasMultipleMilestones = pendingMilestoneIds.value.length > 1;
    final activeMilestone = activeMilestoneId == null
        ? null
        : kAllMilestones.firstWhere((milestone) => milestone.id == activeMilestoneId);

    Future<void> dismissMilestone(String id) async {
      await milestoneService.markSeen(id);
      pendingMilestoneIds.value = pendingMilestoneIds.value.where((mid) => mid != id).toList();
    }

    Future<void> dismissAllMilestones() async {
      final milestoneIds = pendingMilestoneIds.value;
      if (milestoneIds.isEmpty) return;
      await milestoneService.markSeenAll(milestoneIds);
      pendingMilestoneIds.value = [];
    }

    return Column(
      children: [
        if (activeMilestone != null && hasMultipleMilestones)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              style: TextButton.styleFrom(
                padding: const .symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
                minimumSize: .zero,
                tapTargetSize: .shrinkWrap,
                visualDensity: .compact,
                foregroundColor: context.primary,
                textStyle: context.labelMedium?.copyWith(fontWeight: .w600),
              ),
              onPressed: dismissAllMilestones,
              child: const Text('Dismiss all'),
            ).paddingOnly(right: AppSpacing.sm, top: AppSpacing.xs),
          ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: SizeTransition(
                sizeFactor: animation,
                alignment: Alignment.topCenter,
                child: child,
              ),
            );
          },
          child: activeMilestone == null
              ? const SizedBox(key: ValueKey('milestone_hidden'))
              : MilestoneBanner(
                  key: ValueKey('milestone_${activeMilestone.id}'),
                  milestone: activeMilestone,
                  onDismiss: () => dismissMilestone(activeMilestone.id),
                ),
        ),
      ],
    );
  }
}
