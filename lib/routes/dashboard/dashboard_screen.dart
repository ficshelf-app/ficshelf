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
    useAutomaticKeepAlive();

    final db = getIt<FicsDao>();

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
                              FicLibraryRoute(status: ReadStatus.reading.value),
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
                            startDate: startDate,
                            endDate: endDate,
                            previousStartDate: previousStartDate,
                            previousEndDate: previousEndDate,
                            periodDescription: labelForPreset(datePreset),
                          ),
                        ),
                        SizedBox(
                          width: itemWidth,
                          child: AuthorsReadStat(
                            startDate: startDate,
                            endDate: endDate,
                            previousStartDate: previousStartDate,
                            previousEndDate: previousEndDate,
                            periodDescription: labelForPreset(datePreset),
                          ),
                        ),
                        SizedBox(
                          width: width - 16,
                          child: WordsReadStat(
                            startDate: startDate,
                            endDate: endDate,
                            previousStartDate: previousStartDate,
                            previousEndDate: previousEndDate,
                            periodDescription: labelForPreset(datePreset),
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
                    ],
                  ),
                ),
                child: DiscoverySection(
                  category: discoveryCategory,
                  onSeeAll: () {
                    final readStatus = discoveryCategory == "finished"
                        ? ReadStatus.finished.value
                        : ReadStatus.unread.value;
                    context.router.navigate(FicLibraryRoute(status: readStatus));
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
