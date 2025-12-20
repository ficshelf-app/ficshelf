import 'package:awesome_extensions/awesome_extensions.dart';
import 'package:ficshelf/screens/dashboard/date_filter_sheet.dart';
import 'package:ficshelf/components/stats/authors_read_stat.dart';
import 'package:ficshelf/components/stats/fic_carousel_section.dart';
import 'package:ficshelf/components/stats/fics_read_stat.dart';
import 'package:ficshelf/components/stats/words_read_stat.dart';
import 'package:ficshelf/hooks/refresh_trigger_hook.dart';
import 'package:ficshelf/hooks/supabase_hooks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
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
    final selectedPreset = useState("month");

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
      if (startDate.value == null || endDate.value == null || selectedPreset.value == 'all') {
        return null;
      }

      final duration = endDate.value!.difference(startDate.value!);
      final previousEndDate = startDate.value!.subtract(const Duration(days: 1));
      final previousStartDate = previousEndDate.subtract(duration);

      String periodDescription;
      switch (selectedPreset.value) {
        case 'week':
          periodDescription = 'previous 7 days';
          break;
        case 'month':
          periodDescription = 'previous 30 days';
          break;
        case 'year':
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

    final scrollController = useScrollController();

    final allFicsCountFuture = useFuture(
      useMemoized(() {
        return applyDashboardFilters(client.from('fics').select('id.count()')).single();
      }, [refreshTrigger.value]),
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
              primary: true,
              backgroundColor: context.scaffoldBackgroundColor,
              flexibleSpace: const FlexibleSpaceBar(
                title: Text('Dashboard'),
                titlePadding: .only(left: 8.0, bottom: kToolbarHeight * 1.25),
              ),
              bottom: PreferredSize(
                preferredSize: const .fromHeight(kToolbarHeight),
                child: SizedBox(
                  height: kToolbarHeight,
                  child: Row(
                    children: [
                      const Text('Showing stats for: ').bold(),
                      Text(
                        startDate.value == null && endDate.value == null
                            ? 'All Time'
                            : '${DateFormat("MM/dd/yyyy").format(startDate.value!)} - ${DateFormat("MM/dd/yyyy").format(endDate.value!)}',
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.filter_list),
                        onPressed: () async {
                          {
                            final result = await showModalBottomSheet<Map<String, dynamic>?>(
                              useSafeArea: true,
                              isDismissible: false,
                              useRootNavigator: true,
                              context: context,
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
                              selectedPreset.value = (result['preset'] ?? "all") as String;

                              refreshTrigger.value++;
                            }
                          }
                        },
                      ),
                    ],
                  ).paddingStart(8),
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
