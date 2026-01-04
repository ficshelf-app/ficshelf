import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/filter_sheets/date_filter_sheet.dart';
import 'package:ficshelf/components/dashboard/authors_read_stat.dart';
import 'package:ficshelf/components/dashboard/dashboard_category_toggle.dart';
import 'package:ficshelf/components/dashboard/dashboard_section.dart';
import 'package:ficshelf/components/dashboard/dashboard_section_header.dart';
import 'package:ficshelf/components/dashboard/discovery_section.dart';
import 'package:ficshelf/components/dashboard/fic_quick_update_card.dart';
import 'package:ficshelf/components/dashboard/fics_read_stat.dart';
import 'package:ficshelf/components/dashboard/words_read_stat.dart';
import 'package:ficshelf/hooks/query_param_hook.dart';
import 'package:ficshelf/hooks/refresh_trigger_hook.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:ficshelf/models/dashboard_filters.dart';
import 'package:ficshelf/models/enums.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class DashboardScreen extends HookWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    useAutomaticKeepAlive();

    final filters = useQueryState<DashboardFilters>(
      fromParams: DashboardFilters.fromMap,
      toParams: (f) => f.toMap(),
    );

    final refreshTrigger = useRefreshTrigger();

    final repository = useFicRepository();
    final user = useCurrentUser();

    Future<void> refreshData() async {
      refreshTrigger.value++;
    }

    final previousPeriod = useMemoized(() {
      if (filters.value.startDate == null ||
          filters.value.endDate == null ||
          filters.value.datePreset == .all) {
        return null;
      }

      if (filters.value.datePreset == .month || filters.value.datePreset == .lastMonth) {
        final firstDayOfMonth = DateTime(
          filters.value.startDate!.year,
          filters.value.startDate!.month - 1,
          1,
        );
        final lastDayOfMonth = DateTime(
          filters.value.startDate!.year,
          filters.value.startDate!.month,
          0,
        );
        return {
          'startDate': firstDayOfMonth,
          'endDate': lastDayOfMonth,
          'description': 'previous month',
        };
      } else if (filters.value.datePreset == .year || filters.value.datePreset == .lastYear) {
        final firstDayOfYear = DateTime(filters.value.startDate!.year - 1, 1, 1);
        final lastDayOfYear = DateTime(filters.value.startDate!.year, 1, 0);
        return {
          'startDate': firstDayOfYear,
          'endDate': lastDayOfYear,
          'description': 'previous year',
        };
      }
      final duration = filters.value.endDate!.difference(filters.value.startDate!);
      final previousEndDate = filters.value.startDate!.subtract(const Duration(seconds: 1));
      final previousStartDate = previousEndDate.subtract(duration);

      final days = duration.inDays + 1;
      String periodDescription = 'previous $days days';

      return {
        'startDate': previousStartDate,
        'endDate': previousEndDate,
        'description': periodDescription,
      };
    }, [filters.value.startDate, filters.value.endDate, filters.value.datePreset]);

    final String dateFilterLabel = useMemoized(() {
      if (filters.value.datePreset == .all) return 'All Time';
      if (filters.value.datePreset == .month) return 'This Month';
      if (filters.value.datePreset == .year) return 'This Year';
      if (filters.value.datePreset == .lastMonth) return 'Last Month';
      if (filters.value.datePreset == .lastYear) return 'Last Year';
      if (filters.value.datePreset == .custom &&
          filters.value.startDate != null &&
          filters.value.endDate != null) {
        return '${DateFormat("MM/dd/yy").format(filters.value.startDate!)} - ${DateFormat("MM/dd/yy").format(filters.value.endDate!)}';
      }
      if (filters.value.startDate != null && filters.value.endDate != null) {
        return '${DateFormat("MM/dd/yy").format(filters.value.startDate!)} - ${DateFormat("MM/dd/yy").format(filters.value.endDate!)}';
      }
      return 'Date Filter';
    }, [filters.value.startDate, filters.value.endDate, filters.value.datePreset]);

    final openDateFilter = useCallback(() async {
      final result = await showModalBottomSheet<Map<String, dynamic>?>(
        useSafeArea: true,
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        builder: (BuildContext dialogContext) {
          return DateFilterSheet(
            initialStartDate: filters.value.startDate,
            initialEndDate: filters.value.endDate,
            initialPreset: filters.value.datePreset,
          );
        },
      );

      if (result != null) {
        filters.value = filters.value.copyWith(
          startDate: result['startDate'] as DateTime?,
          endDate: result['endDate'] as DateTime?,
          datePreset: (result['preset'] ?? DateFilterPreset.all) as DateFilterPreset,
          clearDates: (result['preset'] ?? DateFilterPreset.all) == DateFilterPreset.all,
        );

        refreshTrigger.value++;
      }
    }, [filters.value, refreshTrigger]);

    final ficsReadingFuture = useFuture(
      useMemoized(() => repository.getReadingFics(user!.id, 5), [refreshTrigger.value]),
    );

    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: const Text('Dashboard')),
      body: RefreshIndicator(
        onRefresh: refreshData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              // 1. Quick Update Section
              if (ficsReadingFuture.hasData && ficsReadingFuture.data!.isNotEmpty)
                DashboardSection(
                  header: DashboardSectionHeader(
                    title: "Quick Update",
                    subtitle: "Continue where you left off",
                    action: ficsReadingFuture.data!.length <= 5
                        ? null
                        : ActionChip(
                            padding: const .symmetric(horizontal: 8, vertical: 4),
                            materialTapTargetSize: .shrinkWrap,
                            label: Text(
                              "View All",
                              style: TextStyle(fontSize: 12, color: context.primary),
                            ),
                            onPressed: () => GoRouter.of(context).go('/fics?readStatus=reading'),
                            visualDensity: .compact,
                            side: .none,
                            backgroundColor: context.surface.withAlpha(150),
                          ),
                  ),
                  child: SizedBox(
                    height: 156,
                    child: LayoutBuilder(
                      builder: (context, constraints) => CarouselView(
                        itemExtent: ficsReadingFuture.data!.length > 1
                            ? constraints.maxWidth - 20
                            : constraints.maxWidth - 8,
                        shrinkExtent: ficsReadingFuture.data!.length > 1
                            ? constraints.maxWidth - 20
                            : constraints.maxWidth - 8,
                        itemSnapping: true,
                        enableSplash: false,
                        elevation: 0,
                        backgroundColor: Colors.transparent,
                        shape: RoundedRectangleBorder(borderRadius: .circular(16)),
                        padding: const .all(0),
                        children: [
                          for (final fic in ficsReadingFuture.data!)
                            FicQuickUpdateCard(
                              fic: fic,
                              onUpdate: refreshData,
                              compact: true,
                              flat: true,
                            ).paddingVertical(4),
                        ],
                      ).paddingHorizontal(4),
                    ),
                  ),
                ),

              // 2. Statistics Section
              DashboardSection(
                header: DashboardSectionHeader(
                  title: "Statistics",
                  subtitle: "Based on reading activity",
                  action: ActionChip(
                    avatar: const Icon(Icons.calendar_today_outlined, size: 14),
                    label: Text(
                      dateFilterLabel,
                      style: TextStyle(fontSize: 12, color: context.primary),
                    ),
                    onPressed: openDateFilter,
                    visualDensity: .compact,
                    side: .none,
                    backgroundColor: context.surface.withAlpha(150),
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final itemWidth = (width - 24) / 2;

                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        SizedBox(
                          width: itemWidth,
                          child: FicsReadStat(
                            startDate: filters.value.startDate,
                            endDate: filters.value.endDate,
                            previousStartDate: previousPeriod?['startDate'] as DateTime?,
                            previousEndDate: previousPeriod?['endDate'] as DateTime?,
                            periodDescription: previousPeriod?['description'] as String?,
                            refreshTrigger: refreshTrigger.value,
                          ),
                        ),
                        SizedBox(
                          width: itemWidth,
                          child: AuthorsReadStat(
                            startDate: filters.value.startDate,
                            endDate: filters.value.endDate,
                            previousStartDate: previousPeriod?['startDate'] as DateTime?,
                            previousEndDate: previousPeriod?['endDate'] as DateTime?,
                            periodDescription: previousPeriod?['description'] as String?,
                            refreshTrigger: refreshTrigger.value,
                          ),
                        ),
                        SizedBox(
                          width: width - 16,
                          child: WordsReadStat(
                            startDate: filters.value.startDate,
                            endDate: filters.value.endDate,
                            previousStartDate: previousPeriod?['startDate'] as DateTime?,
                            previousEndDate: previousPeriod?['endDate'] as DateTime?,
                            periodDescription: previousPeriod?['description'] as String?,
                            refreshTrigger: refreshTrigger.value,
                          ),
                        ),
                      ],
                    ).paddingSymmetric(horizontal: 8, vertical: 8);
                  },
                ),
              ),

              const SizedBox(height: 8),

              // 3. Discovery Section
              DashboardSection(
                header: DashboardSectionHeader(
                  title: "Discovery",
                  subtitle: "See how your library's changed",
                  action: Row(
                    mainAxisSize: .min,
                    children: [
                      DashboardCategoryToggle(
                        label: "Just Added",
                        selected: filters.value.discoveryCategory == "latest",
                        onTap: () =>
                            filters.value = filters.value.copyWith(discoveryCategory: "latest"),
                      ),
                      const SizedBox(width: 4),
                      DashboardCategoryToggle(
                        label: "Recently Finished",
                        selected: filters.value.discoveryCategory == "recentlyFinished",
                        onTap: () => filters.value = filters.value.copyWith(
                          discoveryCategory: "recentlyFinished",
                        ),
                      ),
                    ],
                  ),
                ),
                child: DiscoverySection(
                  refreshTrigger: refreshTrigger.value,
                  category: filters.value.discoveryCategory,
                  onSeeAll: () {
                    final readStatus = filters.value.discoveryCategory == "recentlyFinished"
                        ? "finished"
                        : "unread";
                    GoRouter.of(context).go('/fics?readStatus=$readStatus');
                  },
                ).paddingOnly(top: 8),
              ),

              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}
