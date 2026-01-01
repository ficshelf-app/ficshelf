import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/filter_sheets/date_filter_sheet.dart';
import 'package:ficshelf/components/stats/authors_read_stat.dart';
import 'package:ficshelf/components/stats/fic_carousel_section.dart';
import 'package:ficshelf/components/stats/fic_quick_update_card.dart';
import 'package:ficshelf/components/stats/fics_read_stat.dart';
import 'package:ficshelf/components/stats/words_read_stat.dart';
import 'package:ficshelf/hooks/refresh_trigger_hook.dart';
import 'package:ficshelf/hooks/supabase_hooks.dart';
import 'package:ficshelf/models/enums.dart';
import 'package:ficshelf/models/fic.dart';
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
    final DateTime today = DateTime(now.year, now.month, now.day);

    final startDate = useState<DateTime?>(firstDayOfMonth);
    final endDate = useState<DateTime?>(today);
    final selectedPreset = useState(DateFilterPreset.month);

    final refreshTrigger = useRefreshTrigger();

    final client = useClient();
    final user = useCurrentUser();

    Future<void> refreshData() async {
      refreshTrigger.value++;
    }

    final applyDashboardFilters = useCallback((Query query) {
      query = query.eq('user', user!.id);

      if (startDate.value != null && endDate.value != null) {
        query = query
            .gte('added_at', startDate.value!.toIso8601String())
            .lte('added_at', endDate.value!.add(const Duration(days: 1)).toIso8601String());
      }

      return query;
    }, [refreshTrigger.value]);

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

    final applyPreviousPeriodFilters = useCallback((Query query) {
      if (previousPeriod == null) {
        return query;
      }
      query = query
          .eq('user', user!.id)
          .gte('added_at', (previousPeriod['startDate'] as DateTime).toIso8601String())
          .lte(
            'added_at',
            (previousPeriod['endDate'] as DateTime).add(const Duration(days: 1)).toIso8601String(),
          );
      return query;
    }, [previousPeriod]);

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

    final scrollController = useScrollController();

    final allFicsCountFuture = useFuture(
      useMemoized(() {
        return applyDashboardFilters(client.from('fics').select('id.count()')).single();
      }, [refreshTrigger.value]),
    );

    final ficsReadingFuture = useFuture(
      useMemoized(
        () async =>
            (await client
                    .from('fics')
                    .select()
                    .eq('user', user!.id)
                    .eq('read_status', ReadStatus.reading.value)
                    .order('updated_at', ascending: false)
                    .limit(5))
                .map((e) => Fic.fromJson(e))
                .toList(),
        [refreshTrigger.value],
      ),
    );

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: refreshData,
        child: CustomScrollView(
          controller: scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              automaticallyImplyLeading: false,
              expandedHeight: kToolbarHeight * 3.5,
              pinned: true,
              scrolledUnderElevation: 0,
              backgroundColor: context.scaffoldBackgroundColor,
              flexibleSpace: const FlexibleSpaceBar(
                collapseMode: .parallax,
                title: Text('Dashboard'),
                titlePadding: .only(left: 8.0, bottom: kToolbarHeight),
              ),
              bottom: PreferredSize(
                preferredSize: const .fromHeight(kToolbarHeight),
                child: SizedBox(
                  height: kToolbarHeight,
                  child: Row(
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.calendar_today_outlined, size: 16),
                        label: Text(dateFilterLabel),
                        onPressed: openDateFilter,
                      ),
                    ],
                  ).paddingSymmetric(horizontal: 8),
                ),
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: (allFicsCountFuture.data?['count'] ?? -1) == 0
                  ? Column(
                      mainAxisAlignment: .center,
                      mainAxisSize: .max,
                      children: [
                        Icon(
                          Icons.auto_stories_outlined,
                          size: 120,
                          color: context.primary.withAlpha(127),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          "It's quiet in here...",
                          style: context.headlineSmall,
                          textAlign: .center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Add your first fic to start tracking your reading habits.',
                          style: context.bodyLarge,
                          textAlign: .center,
                        ).paddingSymmetric(horizontal: 24),
                      ],
                    )
                  : Column(
                      mainAxisSize: .min,
                      children: [
                        if (ficsReadingFuture.hasData && ficsReadingFuture.data!.isNotEmpty)
                          Column(
                            mainAxisSize: .min,
                            children: [
                              Padding(
                                padding: const .symmetric(horizontal: 16),
                                child: Row(
                                  mainAxisAlignment: .spaceBetween,
                                  children: [
                                    Text(
                                      "Quick Update",
                                      style: context.titleMedium?.copyWith(fontWeight: .bold),
                                    ),
                                    TextButton(
                                      style: TextButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed: () {
                                        GoRouter.of(context).go('/fics?readStatus=reading');
                                      },
                                      child: const Text("View All"),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(
                                height: 150,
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
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: BorderRadius.all(Radius.zero),
                                    ),
                                    padding: const .all(0),
                                    children: [
                                      for (final fic in ficsReadingFuture.data!)
                                        FicQuickUpdateCard(
                                          fic: fic,
                                          onUpdate: refreshData,
                                          compact: true,
                                        ),
                                    ],
                                  ).paddingHorizontal(4),
                                ),
                              ),
                            ],
                          ),
                        FicsReadStat(
                          applyDashboardFilters: applyDashboardFilters,
                          applyPreviousPeriodFilters: previousPeriod != null
                              ? applyPreviousPeriodFilters
                              : null,
                          periodDescription: previousPeriod?['description'] as String?,
                          refreshTrigger: refreshTrigger.value,
                        ).paddingHorizontal(4),
                        WordsReadStat(
                          applyDashboardFilters: applyDashboardFilters,
                          applyPreviousPeriodFilters: previousPeriod != null
                              ? applyPreviousPeriodFilters
                              : null,
                          periodDescription: previousPeriod?['description'] as String?,
                          refreshTrigger: refreshTrigger.value,
                        ).paddingHorizontal(4),
                        AuthorsReadStat(
                          applyDashboardFilters: applyDashboardFilters,
                          applyPreviousPeriodFilters: previousPeriod != null
                              ? applyPreviousPeriodFilters
                              : null,
                          periodDescription: previousPeriod?['description'] as String?,
                          refreshTrigger: refreshTrigger.value,
                        ).paddingHorizontal(4),
                        FicCarouselSection(refreshTrigger: refreshTrigger.value),
                      ],
                    ).paddingVertical(8),
            ),
          ],
        ),
      ),
    );
  }
}
