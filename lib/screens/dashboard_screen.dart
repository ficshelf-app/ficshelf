import 'package:awesome_extensions/awesome_extensions.dart';
import 'package:fic_tracker/components/dialogs/date_filter_dialog_content.dart';
import 'package:fic_tracker/components/stats/authors_read_stat.dart';
import 'package:fic_tracker/components/stats/fic_carousel_section.dart';
import 'package:fic_tracker/components/stats/fics_read_stat.dart';
import 'package:fic_tracker/components/stats/last_fic_finished_card.dart';
import 'package:fic_tracker/components/stats/words_read_stat.dart';
import 'package:fic_tracker/hooks/refresh_trigger_hook.dart';
import 'package:fic_tracker/hooks/supabase_hooks.dart';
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
            .lte(
              'added_at',
              endDate.value!.add(const Duration(days: 1)).toIso8601String(),
            );
      }

      return query;
    }, [startDate, endDate, refreshTrigger]);

    final scrollController = useScrollController();

    final allFicsCountFuture = useFuture(
      useMemoized(() {
        return applyDashboardFilters(
          client.from('fics').select('id.count()'),
        ).single();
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
              forceElevated: true,
              primary: true,
              backgroundColor: context.primary,
              foregroundColor: context.onPrimary,
              flexibleSpace: FlexibleSpaceBar(
                title: const Text('Dashboard').textColor(context.onPrimary),
                titlePadding: const EdgeInsets.only(
                  left: 8.0,
                  bottom: kToolbarHeight * 1.25,
                ),
                background: Container(color: context.primary),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(kToolbarHeight),
                child: Container(
                  height: kToolbarHeight,
                  color: context.primary,
                  child: Row(
                    children: [
                      const Text(
                        'Showing stats for: ',
                      ).textColor(context.onPrimary).bold(),
                      Text(
                        startDate.value == null && endDate.value == null
                            ? 'All Time'
                            : '${DateFormat("MM/dd/yyyy").format(startDate.value!)} - ${DateFormat("MM/dd/yyyy").format(endDate.value!)}',
                      ).textColor(context.onPrimary),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.filter_list),
                        color: context.onPrimary,
                        onPressed: () async {
                          {
                            final result =
                                await showDialog<Map<String, dynamic>?>(
                                  context: context,
                                  builder: (BuildContext dialogContext) {
                                    return DateFilterDialogContent(
                                      initialStartDate: startDate.value,
                                      initialEndDate: endDate.value,
                                      initialPreset: selectedPreset.value,
                                    );
                                  },
                                );

                            if (result != null) {
                              startDate.value =
                                  result['startDate'] as DateTime?;
                              endDate.value = result['endDate'] as DateTime?;
                              selectedPreset.value =
                                  (result['preset'] ?? "all") as String;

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
              child: (allFicsCountFuture.data?['count'] ?? 0) == 0
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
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
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Add your first fic to start tracking your reading habits.',
                          style: context.bodyLarge,
                          textAlign: TextAlign.center,
                        ).paddingSymmetric(horizontal: 24),
                      ],
                    )
                  : Column(
                      mainAxisSize: .min,
                      children: [
                        WordsReadStat(
                          applyDashboardFilters: applyDashboardFilters,
                          refreshTrigger: refreshTrigger.value,
                        ).paddingHorizontal(4),
                        Row(
                          mainAxisSize: MainAxisSize.max,
                          children: [
                            FicsReadStat(
                              applyDashboardFilters: applyDashboardFilters,
                              refreshTrigger: refreshTrigger.value,
                            ).expanded(),
                            AuthorsReadStat(
                              applyDashboardFilters: applyDashboardFilters,
                              refreshTrigger: refreshTrigger.value,
                            ).expanded(),
                          ],
                        ).paddingHorizontal(4),
                        const Divider().paddingAll(16),
                        FicCarouselSection(
                          refreshTrigger: refreshTrigger.value,
                        ),
                        LastFicFinishedCard(
                          refreshTrigger: refreshTrigger.value,
                        ).paddingHorizontal(4),
                      ],
                    ).paddingVertical(8),
            ),
          ],
        ),
      ),
    );
  }
}
