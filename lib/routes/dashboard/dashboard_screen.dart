import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/models/milestone.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/routes/dashboard/components/stats/authors_read_stat.dart';
import 'package:ficshelf/routes/dashboard/components/dashboard_category_toggle.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/routes/dashboard/components/discovery_section.dart';
import 'package:ficshelf/routes/dashboard/components/milestone_banner.dart';
import 'package:ficshelf/routes/dashboard/components/milestone_grid.dart';
import 'package:ficshelf/routes/dashboard/components/quick_update_section.dart';
import 'package:ficshelf/routes/dashboard/components/stats/fics_read_stat.dart';
import 'package:ficshelf/routes/dashboard/components/stats/words_read_stat.dart';
import 'package:ficshelf/components/date_filter_sheet.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/milestone_service.dart';
import 'package:ficshelf/utils/date_preset.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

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

    final dateFilterLabel = useMemoized(() => labelForPreset(datePreset), [datePreset]);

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
      useMemoized(() => db.getCurrentlyReading(6).watch()),
    );
    final currentlyReading = currentlyReadingSnapshot.data ?? const [];
    final showQuickUpdate = useState(false);

    useEffect(() {
      Timer? hideTimer;

      if (currentlyReadingSnapshot.hasData && currentlyReading.isNotEmpty) {
        showQuickUpdate.value = true;
      } else if (currentlyReadingSnapshot.hasData && currentlyReading.isEmpty) {
        hideTimer = Timer(const Duration(milliseconds: 250), () {
          showQuickUpdate.value = false;
        });
      }

      return () => hideTimer?.cancel();
    }, [currentlyReadingSnapshot.hasData, currentlyReading.length]);

    // ─── Feeling Lucky ────────────────────────────────────────────────────────
    final isLuckyLoading = useState(false);

    final onFeelingLucky = useCallback(() async {
      if (isLuckyLoading.value) return;
      isLuckyLoading.value = true;
      try {
        final fic = await db.getRandomUnread();
        if (!context.mounted) return;
        if (fic == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No unread fics to discover! Add some to get started.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else {
          context.router.push(DetailsRoute(ficId: fic.id));
        }
      } finally {
        isLuckyLoading.value = false;
      }
    }, [isLuckyLoading]);

    // ─── Milestones ───────────────────────────────────────────────────────────
    final statsSnapshot = useStream(
      useMemoized(() => db.watchMilestoneStats().watchSingleOrNull()),
    );
    final currentStats = statsSnapshot.data;

    // Queue of milestone IDs to show as banners.
    final pendingMilestoneIds = useState<List<String>>([]);

    useEffect(() {
      if (currentStats == null) return null;
      final newlyUnlocked = milestoneService.checkUnlocked(currentStats);
      if (newlyUnlocked.isNotEmpty) {
        final existing = pendingMilestoneIds.value.toSet();
        final toAdd = newlyUnlocked.where((id) => !existing.contains(id)).toList();
        if (toAdd.isNotEmpty) {
          pendingMilestoneIds.value = [...pendingMilestoneIds.value, ...toAdd];
        }
      }
      return null;
    }, [currentStats]);

    final activeMilestoneId = pendingMilestoneIds.value.isNotEmpty
        ? pendingMilestoneIds.value.first
        : null;
    final activeMilestone = activeMilestoneId != null
        ? kAllMilestones.firstWhere((m) => m.id == activeMilestoneId)
        : null;

    final dismissMilestone = useCallback((String id) async {
      await milestoneService.markSeen(id);
      pendingMilestoneIds.value = pendingMilestoneIds.value.where((mid) => mid != id).toList();
    }, [pendingMilestoneIds]);

    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: const Text('Dashboard')),
      body: RefreshIndicator(
        onRefresh: db.triggerRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              // ── Milestone Banner ──────────────────────────────────────────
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
                child: activeMilestone != null
                    ? MilestoneBanner(
                        key: ValueKey('milestone_${activeMilestone.id}'),
                        milestone: activeMilestone,
                        onDismiss: () => dismissMilestone(activeMilestone.id),
                      )
                    : const SizedBox(key: ValueKey('milestone_hidden')),
              ),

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
                child: showQuickUpdate.value && currentlyReadingSnapshot.hasData
                    ? AppSection(
                        key: const ValueKey('quick-update-visible'),
                        header: AppSectionHeader(
                          title: "Quick Update",
                          subtitle: "Continue where you left off",
                          action: currentlyReading.length <= 5
                              ? null
                              : ActionChip(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  label: Text(
                                    "View All",
                                    style: TextStyle(fontSize: 12, color: context.primary),
                                  ),
                                  onPressed: () => context.router.navigate(
                                    LibraryRoute(status: ReadStatus.reading.value),
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  side: BorderSide.none,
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
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              padding: const EdgeInsets.all(0),
                              children: [
                                for (final fic in currentlyReading.take(5))
                                  QuickUpdateSection(fic: fic, flat: true).paddingVertical(4),
                              ],
                            ).paddingHorizontal(4),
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
                        fontSize: 12,
                        color: context.primary,
                        overflow: TextOverflow.visible,
                      ),
                    ),
                    onPressed: openDateFilter,
                    visualDensity: VisualDensity.compact,
                    side: BorderSide.none,
                    backgroundColor: context.surface.alphaPercent(59),
                  ),
                ),
                child: Column(
                  spacing: 2,
                  children: [
                    Row(
                      spacing: 2,
                      children: [
                        SizedBox(
                          width: (context.width - 18) / 2,
                          child: FicsReadStat(
                            startDate: startDate,
                            endDate: endDate,
                            previousStartDate: previousStartDate,
                            previousEndDate: previousEndDate,
                            periodDescription: labelForPresetPrevious(datePreset),
                          ),
                        ),
                        SizedBox(
                          width: (context.width - 18) / 2,
                          child: AuthorsReadStat(
                            startDate: startDate,
                            endDate: endDate,
                            previousStartDate: previousStartDate,
                            previousEndDate: previousEndDate,
                            periodDescription: labelForPresetPrevious(datePreset),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        SizedBox(
                          width: context.width - 16,
                          child: WordsReadStat(
                            startDate: startDate,
                            endDate: endDate,
                            previousStartDate: previousStartDate,
                            previousEndDate: previousEndDate,
                            periodDescription: labelForPresetPrevious(datePreset),
                          ),
                        ),
                      ],
                    ),
                  ],
                ).paddingSymmetric(horizontal: 8, vertical: 8),
              ),

              const SizedBox(height: 8),

              // ── Discovery (with Feeling Lucky) ────────────────────────────
              AppSection(
                header: AppSectionHeader(
                  title: "Discovery",
                  subtitle: "See how your library's changed",
                  action: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DashboardCategoryToggle(
                        label: "Just Added",
                        selected: discoveryCategory == "latest",
                        onTap: () => context.router.navigate(
                          DashboardRoute(start: start, end: end, preset: preset),
                        ),
                      ),
                      const SizedBox(width: 4),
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
                      const SizedBox(width: 4),
                      ActionChip(
                        avatar: isLuckyLoading.value
                            ? SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: context.primary,
                                ),
                              )
                            : const Icon(Icons.casino_outlined, size: 14),
                        label: const Text("Lucky", style: TextStyle(fontSize: 12)),
                        onPressed: isLuckyLoading.value ? null : onFeelingLucky,
                        visualDensity: VisualDensity.compact,
                        side: BorderSide.none,
                        backgroundColor: context.surface.alphaPercent(59),
                      ),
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
                ).paddingOnly(top: 8),
              ),

              const SizedBox(height: 8),

              // ── Milestones ────────────────────────────────────────────────
              AppSection(
                header: const AppSectionHeader(
                  title: "Milestones",
                  subtitle: "Your reading achievements",
                ),
                child: MilestoneGrid(stats: currentStats).paddingOnly(bottom: 4),
              ),

              const SizedBox(height: 120),
            ],
          ),
        ),
      ),
    );
  }
}
