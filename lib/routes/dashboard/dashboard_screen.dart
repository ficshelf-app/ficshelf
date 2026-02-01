import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/routes/dashboard/components/stats/authors_read_stat.dart';
import 'package:ficshelf/routes/dashboard/components/dashboard_category_toggle.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/routes/dashboard/components/discovery_section.dart';
import 'package:ficshelf/routes/dashboard/components/quick_update_card.dart';
import 'package:ficshelf/routes/dashboard/components/stats/fics_read_stat.dart';
import 'package:ficshelf/routes/dashboard/components/stats/words_read_stat.dart';
import 'package:ficshelf/components/date_filter_sheet.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/routes/dashboard/models/dashboard_filters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

@RoutePage()
class DashboardScreen extends HookWidget {
  final String? dateMin;
  final String? dateMax;
  final String? datePreset;
  final String? category;

  const DashboardScreen({
    super.key,
    @QueryParam('date_min') this.dateMin,
    @QueryParam('date_max') this.dateMax,
    @QueryParam('date_preset') this.datePreset,
    @QueryParam('category') this.category,
  });

  @override
  Widget build(BuildContext context) {
    useAutomaticKeepAlive();

    final db = getIt<FicsDao>();

    final initialFilters = useMemoized(
      () => DashboardFilters.fromMap({
        if (datePreset != null) 'date_preset': datePreset!,
        if (dateMin != null) 'date_min': dateMin!,
        if (dateMax != null) 'date_max': dateMax!,
        if (category != null) 'category': category!,
      }),
      [datePreset, dateMin, dateMax, category],
    );

    final filters = useState<DashboardFilters>(initialFilters);

    // Sync state if URL changes
    useEffect(() {
      if (filters.value != initialFilters) {
        filters.value = initialFilters;
      }
      return null;
    }, [initialFilters]);

    // Sync URL if state changes
    useEffect(() {
      final newParams = filters.value.toMap();
      final currentParams = context.router.current.queryParams.rawMap;

      bool changed = false;
      if (newParams.length != currentParams.length) {
        changed = true;
      } else {
        for (final key in newParams.keys) {
          if (newParams[key] != currentParams[key]) {
            changed = true;
            break;
          }
        }
      }

      if (changed) {
        Future.microtask(() {
          if (context.mounted) {
            context.router.navigate(
              DashboardRoute(
                datePreset: newParams['date_preset'],
                dateMin: newParams['date_min'],
                dateMax: newParams['date_max'],
                category: newParams['category'],
              ),
            );
          }
        });
      }
      return null;
    }, [filters.value]);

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
      }
    }, [filters.value]);

    final currentlyReadingSnapshot = useStream(
      useMemoized(() => db.getCurrentlyReading(5).watch()),
    );

    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: const Text('Dashboard')),
      body: RefreshIndicator(
        onRefresh: db.triggerRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              // 1. Quick Update Section
              if (currentlyReadingSnapshot.hasData && currentlyReadingSnapshot.data!.isNotEmpty)
                AppSection(
                  header: AppSectionHeader(
                    title: "Quick Update",
                    subtitle: "Continue where you left off",
                    action: currentlyReadingSnapshot.data!.length <= 5
                        ? null
                        : ActionChip(
                            padding: const .symmetric(horizontal: 8, vertical: 4),
                            materialTapTargetSize: .shrinkWrap,
                            label: Text(
                              "View All",
                              style: TextStyle(fontSize: 12, color: context.primary),
                            ),
                            onPressed: () => context.router.navigate(
                              FicLibraryRoute(readStatus: ReadStatus.reading.value),
                            ),
                            visualDensity: .compact,
                            side: .none,
                            backgroundColor: context.surface.withAlpha(150),
                          ),
                  ),
                  child: SizedBox(
                    height: 156,
                    child: LayoutBuilder(
                      builder: (context, constraints) => CarouselView(
                        itemExtent: currentlyReadingSnapshot.data!.length > 1
                            ? constraints.maxWidth - 20
                            : constraints.maxWidth - 8,
                        shrinkExtent: currentlyReadingSnapshot.data!.length > 1
                            ? constraints.maxWidth - 20
                            : constraints.maxWidth - 8,
                        itemSnapping: true,
                        enableSplash: false,
                        elevation: 0,
                        backgroundColor: Colors.transparent,
                        shape: RoundedRectangleBorder(borderRadius: .circular(16)),
                        padding: const .all(0),
                        children: [
                          for (final fic in currentlyReadingSnapshot.data!)
                            QuickUpdateCard(fic: fic, compact: true, flat: true).paddingVertical(4),
                        ],
                      ).paddingHorizontal(4),
                    ),
                  ),
                ),

              // 2. Statistics Section
              AppSection(
                header: AppSectionHeader(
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
                          ),
                        ),
                      ],
                    ).paddingSymmetric(horizontal: 8, vertical: 8);
                  },
                ),
              ),

              const SizedBox(height: 8),

              // 3. Discovery Section
              AppSection(
                header: AppSectionHeader(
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
                  category: filters.value.discoveryCategory,
                  onSeeAll: () {
                    final readStatus = filters.value.discoveryCategory == "recentlyFinished"
                        ? ReadStatus.finished.value
                        : ReadStatus.unread.value;
                    context.router.navigate(FicLibraryRoute(readStatus: readStatus));
                  },
                ).paddingOnly(top: 8),
              ),

              const SizedBox(height: 120),
            ],
          ),
        ),
      ),
    );
  }
}
