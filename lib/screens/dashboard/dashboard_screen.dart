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
import 'package:ficshelf/hooks/refresh_trigger_hook.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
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

    final DateTime now = DateTime.now();
    final DateTime firstDayOfMonth = DateTime(now.year, now.month, 1);
    final DateTime lastDayOfMonth = DateTime(
      now.year,
      now.month + 1,
      1,
    ).subtract(const Duration(days: 1));

    final startDate = useState<DateTime?>(firstDayOfMonth);
    final endDate = useState<DateTime?>(lastDayOfMonth);
    final selectedPreset = useState(DateFilterPreset.month);

    final refreshTrigger = useRefreshTrigger();

    final repository = useFicRepository();
    final user = useCurrentUser();

    Future<void> refreshData() async {
      refreshTrigger.value++;
    }

    final previousPeriod = useMemoized(() {
      if (startDate.value == null || endDate.value == null || selectedPreset.value == .all) {
        return null;
      }

      final duration = endDate.value!.difference(startDate.value!);
      final previousEndDate = startDate.value!.subtract(const Duration(days: 1));
      final previousStartDate = previousEndDate.subtract(duration);

      String periodDescription;
      switch (selectedPreset.value) {
        case .month:
          periodDescription = 'previous 30 days';
          break;
        case .year:
          periodDescription = 'previous year';
          break;
        default:
          final days = duration.inDays + 1;
          periodDescription = 'previous $days days';
      }

      return {
        'startDate': previousStartDate,
        'endDate': previousEndDate,
        'description': periodDescription,
      };
    }, [startDate.value, endDate.value, selectedPreset.value]);

    final String dateFilterLabel = useMemoized(() {
      if (selectedPreset.value == .all) return 'All Time';
      if (selectedPreset.value == .month) return 'This Month';
      if (selectedPreset.value == .year) return 'This Year';
      if (selectedPreset.value == .lastMonth) return 'Last Month';
      if (selectedPreset.value == .lastYear) return 'Last Year';
      if (selectedPreset.value == .custom && startDate.value != null && endDate.value != null) {
        return '${DateFormat("MM/dd/yy").format(startDate.value!)} - ${DateFormat("MM/dd/yy").format(endDate.value!)}';
      }
      if (startDate.value != null && endDate.value != null) {
        return '${DateFormat("MM/dd/yy").format(startDate.value!)} - ${DateFormat("MM/dd/yy").format(endDate.value!)}';
      }
      return 'Date Filter';
    }, [startDate.value, endDate.value, selectedPreset.value]);

    final discoveryCategory = useState("latest");

    final openDateFilter = useCallback(() async {
      final result = await showModalBottomSheet<Map<String, dynamic>?>(
        useSafeArea: true,
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        builder: (BuildContext dialogContext) {
          return DateFilterSheet(
            initialStartDate: startDate.value,
            initialEndDate: endDate.value,
            initialPreset: selectedPreset.value,
          );
        },
      );

      if (result != null) {
        startDate.value = result['startDate'] as DateTime?;
        endDate.value = result['endDate'] as DateTime?;
        selectedPreset.value = (result['preset'] ?? DateFilterPreset.all) as DateFilterPreset;

        refreshTrigger.value++;
      }
    }, [startDate.value, endDate.value, selectedPreset.value, refreshTrigger]);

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
                    action: ActionChip(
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
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                    side: BorderSide.none,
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
                            startDate: startDate.value,
                            endDate: endDate.value,
                            previousStartDate: previousPeriod?['startDate'] as DateTime?,
                            previousEndDate: previousPeriod?['endDate'] as DateTime?,
                            periodDescription: previousPeriod?['description'] as String?,
                            refreshTrigger: refreshTrigger.value,
                          ),
                        ),
                        SizedBox(
                          width: itemWidth,
                          child: AuthorsReadStat(
                            startDate: startDate.value,
                            endDate: endDate.value,
                            previousStartDate: previousPeriod?['startDate'] as DateTime?,
                            previousEndDate: previousPeriod?['endDate'] as DateTime?,
                            periodDescription: previousPeriod?['description'] as String?,
                            refreshTrigger: refreshTrigger.value,
                          ),
                        ),
                        SizedBox(
                          width: width - 16,
                          child: WordsReadStat(
                            startDate: startDate.value,
                            endDate: endDate.value,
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
                        selected: discoveryCategory.value == "latest",
                        onTap: () => discoveryCategory.value = "latest",
                      ),
                      const SizedBox(width: 4),
                      DashboardCategoryToggle(
                        label: "Recently Finished",
                        selected: discoveryCategory.value == "recentlyFinished",
                        onTap: () => discoveryCategory.value = "recentlyFinished",
                      ),
                    ],
                  ),
                ),
                child: DiscoverySection(
                  refreshTrigger: refreshTrigger.value,
                  category: discoveryCategory.value,
                  onSeeAll: () {
                    final readStatus = discoveryCategory.value == "recentlyFinished"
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
