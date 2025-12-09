import 'package:awesome_extensions/awesome_extensions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fic_tracker/components/date_filter_dialog_content.dart';
import 'package:fic_tracker/components/stats/authors_read_stat.dart';
import 'package:fic_tracker/components/stats/fic_carousel_section.dart';
import 'package:fic_tracker/components/stats/fics_read_stat.dart';
import 'package:fic_tracker/components/stats/last_fic_finished_card.dart';
import 'package:fic_tracker/components/stats/words_read_stat.dart';
import 'package:fic_tracker/models/refresh_required.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
    final selectedPreset = useState<String>("month");

    final refreshTrigger = useRefreshTrigger();

    Future<void> refreshData() async {
      refreshTrigger.value++;
    }

    final ficsQuery = useMemoized(() {
      Query query = FirebaseFirestore.instance
          .collection('fics')
          .where('addedBy', isEqualTo: FirebaseAuth.instance.currentUser!.uid);

      if (startDate.value != null && endDate.value != null) {
        query = query
            .where(
              'added',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate.value!),
            )
            .where(
              'added',
              isLessThanOrEqualTo: Timestamp.fromDate(
                endDate.value!.add(const Duration(days: 1)),
              ),
            );
      }

      return query;
    }, [startDate.value, endDate.value, refreshTrigger.value]);

    final scrollController = useScrollController();

    final allFicsCountFuture = useFuture(
      useMemoized(() {
        return ficsQuery.count().get();
      }, [refreshTrigger.value]),
    );

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: refreshData,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          controller: scrollController,
          slivers: [
            SliverAppBar(
              automaticallyImplyLeading: false,
              expandedHeight: kToolbarHeight * 2 + 8,
              pinned: true,
              floating: true,
              backgroundColor: context.primaryColor,
              foregroundColor: context.onPrimary,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  'Dashboard',
                ).textColor(context.onPrimary).paddingStart(8),
                background: Container(color: context.primaryColor),
              ),
            ),
            SliverPersistentHeader(
              delegate: _SliverAppBarDelegate(
                minHeight: kToolbarHeight,
                maxHeight: kToolbarHeight,
                startDate: startDate.value,
                endDate: endDate.value,
                selectedPreset: selectedPreset.value,
                onDateChange: (result) {
                  startDate.value = result['startDate'] as DateTime?;
                  endDate.value = result['endDate'] as DateTime?;
                  selectedPreset.value = (result['preset'] ?? "all") as String;
                  refreshTrigger.value++;
                },
              ),
            ),
            SliverFillRemaining(
              child: Builder(
                builder: (context) {
                  if (allFicsCountFuture.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (allFicsCountFuture.data?.count == 0) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.auto_stories_outlined,
                            size: 120,
                            color: context.primaryColor.withAlpha(127),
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
                      ),
                    );
                  } else {
                    return RefreshIndicator(
                      onRefresh: refreshData,
                      child: ListView(
                        shrinkWrap: true,
                        primary: false,
                        children: [
                          FicCarouselSection(
                            refreshTrigger: refreshTrigger.value,
                          ),
                          LastFicFinishedCard(
                            refreshTrigger: refreshTrigger.value,
                          ),
                          WordsReadStat(
                            ficsQuery: ficsQuery,
                            refreshTrigger: refreshTrigger.value,
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.max,
                            children: [
                              FicsReadStat(
                                ficsQuery: ficsQuery,
                                refreshTrigger: refreshTrigger.value,
                              ).expanded(),
                              AuthorsReadStat(
                                ficsQuery: ficsQuery,
                                refreshTrigger: refreshTrigger.value,
                              ).expanded(),
                            ],
                          ),
                        ],
                      ),
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate({
    required this.minHeight,
    required this.maxHeight,
    required this.startDate,
    required this.endDate,
    required this.selectedPreset,
    required this.onDateChange,
  });

  final double minHeight;
  final double maxHeight;
  final DateTime? startDate;
  final DateTime? endDate;
  final String selectedPreset;
  final ValueChanged<Map<String, dynamic>> onDateChange;

  @override
  double get minExtent => minHeight;

  @override
  double get maxExtent => maxHeight;

  Future<void> showFilterDialog(BuildContext context) async {
    final result = await showDialog<Map<String, dynamic>?>(
      context: context,
      builder: (BuildContext dialogContext) {
        return DateFilterDialogContent(
          initialStartDate: startDate,
          initialEndDate: endDate,
          initialPreset: selectedPreset,
        );
      },
    );

    if (result != null) {
      onDateChange(result);
    }
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      height: maxExtent,
      color: context.primaryColor,
      child: Row(
        children: [
          const Text('Showing stats for: ').textColor(context.onPrimary).bold(),
          Text(
            startDate == null && endDate == null
                ? 'All Time'
                : '${DateFormat("MM/dd/yyyy").format(startDate!)} - ${DateFormat("MM/dd/yyyy").format(endDate!)}',
          ).textColor(context.onPrimary),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.filter_list),
            color: context.onPrimary,
            onPressed: () => showFilterDialog(context),
          ),
        ],
      ).paddingStart(16),
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return maxHeight != oldDelegate.maxHeight ||
        minHeight != oldDelegate.minHeight ||
        startDate != oldDelegate.startDate ||
        endDate != oldDelegate.endDate ||
        selectedPreset != oldDelegate.selectedPreset;
  }
}
