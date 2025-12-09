import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fic_tracker/components/date_filter_dialog_content.dart';
import 'package:fic_tracker/models/fic_doc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fic_tracker/components/stat_card.dart';
import 'package:fic_tracker/components/fic_detail_card.dart';
import 'package:fic_tracker/components/fic_cover_carousel.dart'; // Import the new carousel
import 'package:intl/intl.dart';

class DashboardScreen extends HookWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    useAutomaticKeepAlive();
    // Default to current month: first day to today
    final DateTime now = DateTime.now();
    final DateTime firstDayOfMonth = DateTime(now.year, now.month, 1);
    final DateTime today = DateTime(now.year, now.month, now.day);

    final startDate = useState<DateTime?>(firstDayOfMonth);
    final endDate = useState<DateTime?>(today);
    final selectedPreset = useState<String>("month");

    // State to trigger refresh
    final refreshTrigger = useState<int>(0);

    // Function to trigger a refresh
    Future<void> _refreshData() async {
      refreshTrigger.value++;
    }

    // This useMemoized now depends on startDate, endDate, and refreshTrigger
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
            ); // End of day
      }

      return query;
    }, [startDate.value, endDate.value, refreshTrigger.value]);

    final ficsSnapshot = useFuture(
      useMemoized(() => ficsQuery.get(), [ficsQuery]),
    );

    // Use count aggregation for totalFics
    final totalFicsFuture = useFuture(
      useMemoized(() {
        return ficsQuery.count().get();
      }, [ficsQuery]),
    );

    final totalWordsFuture = useFuture(
      useMemoized(() {
        return ficsQuery.aggregate(sum("words")).get();
      }, [ficsQuery]),
    );

    final latestAddedFicFuture = useFuture(
      useMemoized(() {
        return FirebaseFirestore.instance
            .collection('fics')
            .where('addedBy', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
            .orderBy('added', descending: true)
            .limit(1)
            .get();
      }, [refreshTrigger.value]),
    );

    final latestFinishedFicFuture = useFuture(
      useMemoized(() {
        return FirebaseFirestore.instance
            .collection('fics')
            .where('addedBy', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
            .where('readStatus', isEqualTo: 'finished')
            .orderBy('finished', descending: true)
            .limit(1)
            .get();
      }, [refreshTrigger.value]),
    );

    // New futures for the carousel
    final inProgressFicsFuture = useFuture(
      useMemoized(() {
        return FirebaseFirestore.instance
            .collection('fics')
            .where('addedBy', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
            .where('readStatus', isEqualTo: 'in-progress')
            .orderBy('added', descending: true)
            .limit(5)
            .get();
      }, [refreshTrigger.value]),
    );

    final unreadFicsFuture = useFuture(
      useMemoized(() {
        return FirebaseFirestore.instance
            .collection('fics')
            .where('addedBy', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
            .where('readStatus', isEqualTo: 'unread')
            .orderBy('added', descending: true)
            .limit(5)
            .get();
      }, [refreshTrigger.value]),
    );

    final latestFicsFuture = useFuture(
      useMemoized(() {
        return FirebaseFirestore.instance
            .collection('fics')
            .where('addedBy', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
            .orderBy('added', descending: true)
            .limit(5)
            .get();
      }, [refreshTrigger.value]),
    );

    final loadedDashboardData = useState<Map<String, dynamic>?>(null);
    final scrollController = useScrollController();

    useEffect(
      () {
        if (ficsSnapshot.hasData &&
            totalFicsFuture.hasData &&
            totalWordsFuture.hasData &&
            latestAddedFicFuture.hasData &&
            latestFinishedFicFuture.hasData &&
            inProgressFicsFuture.hasData &&
            unreadFicsFuture.hasData &&
            latestFicsFuture.hasData) {
          final docs = ficsSnapshot.data!.docs;
          final totalFics = totalFicsFuture.data!.count;
          final totalWords = totalWordsFuture.data!.getSum("words");

          final authors = docs
              .map((doc) => doc['author'] as String?)
              .where((author) => author != null)
              .toSet();
          final totalAuthors = authors.length;

          final latestAddedFicDoc = latestAddedFicFuture.data!.docs.isNotEmpty
              ? latestAddedFicFuture.data!.docs.first
              : null;
          final latestAddedFic = latestAddedFicDoc != null
              ? FicDoc.fromJson(latestAddedFicDoc.id, latestAddedFicDoc.data())
              : null;

          final latestFinishedFicDoc =
              latestFinishedFicFuture.data!.docs.isNotEmpty
              ? latestFinishedFicFuture.data!.docs.first
              : null;
          final latestFinishedFic = latestFinishedFicDoc != null
              ? FicDoc.fromJson(
                  latestFinishedFicDoc.id,
                  latestFinishedFicDoc.data(),
                )
              : null;

          final inProgressFics = inProgressFicsFuture.data!.docs
              .map((doc) => FicDoc.fromJson(doc.id, doc.data()))
              .toList();
          final unreadFics = unreadFicsFuture.data!.docs
              .map((doc) => FicDoc.fromJson(doc.id, doc.data()))
              .toList();
          final latestFics = latestFicsFuture.data!.docs
              .map((doc) => FicDoc.fromJson(doc.id, doc.data()))
              .toList();

          loadedDashboardData.value = {
            'docs': docs,
            'totalFics': totalFics,
            'totalWords': totalWords,
            'totalAuthors': totalAuthors,
            'latestAddedFic': latestAddedFic,
            'latestFinishedFic': latestFinishedFic,
            'inProgressFics': inProgressFics,
            'unreadFics': unreadFics,
            'latestFics': latestFics,
          };
        }
        return null;
      },
      [
        ficsSnapshot.hasData,
        totalFicsFuture.hasData,
        totalWordsFuture.hasData,
        latestAddedFicFuture.hasData,
        latestFinishedFicFuture.hasData,
        inProgressFicsFuture.hasData,
        unreadFicsFuture.hasData,
        latestFicsFuture.hasData,
        ficsSnapshot.data,
        totalFicsFuture.data,
        totalWordsFuture.data,
        latestAddedFicFuture.data,
        latestFinishedFicFuture.data,
        inProgressFicsFuture.data,
        unreadFicsFuture.data,
        latestFicsFuture.data,
      ],
    );

    useEffect(
      () {
        print(ficsSnapshot.error);
        print(totalFicsFuture.error);
        print(latestAddedFicFuture.error);
        print(latestFinishedFicFuture.error);
        print(inProgressFicsFuture.error);
        print(unreadFicsFuture.error);
        print(latestFicsFuture.error);
      },
      [
        ficsSnapshot,
        totalFicsFuture,
        latestAddedFicFuture,
        latestFinishedFicFuture,
        inProgressFicsFuture,
        unreadFicsFuture,
        latestFicsFuture,
      ],
    );

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refreshData,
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
                  print("HERE");
                  startDate.value = result['startDate'] as DateTime?;
                  endDate.value = result['endDate'] as DateTime?;
                  selectedPreset.value = (result['preset'] ?? "all") as String;
                  refreshTrigger.value++;
                },
              ),
            ),
            SliverFillRemaining(
              child: RefreshIndicator(
                onRefresh: _refreshData,
                child: Builder(
                  builder: (context) {
                    final bool anyFutureHasError =
                        ficsSnapshot.hasError ||
                        totalFicsFuture.hasError ||
                        latestAddedFicFuture.hasError ||
                        latestFinishedFicFuture.hasError ||
                        inProgressFicsFuture.hasError ||
                        unreadFicsFuture.hasError ||
                        latestFicsFuture.hasError;

                    final bool anyFutureIsLoading =
                        ficsSnapshot.connectionState ==
                            ConnectionState.waiting ||
                        totalFicsFuture.connectionState ==
                            ConnectionState.waiting ||
                        totalWordsFuture.connectionState ==
                            ConnectionState.waiting ||
                        latestAddedFicFuture.connectionState ==
                            ConnectionState.waiting ||
                        latestFinishedFicFuture.connectionState ==
                            ConnectionState.waiting ||
                        inProgressFicsFuture.connectionState ==
                            ConnectionState.waiting ||
                        unreadFicsFuture.connectionState ==
                            ConnectionState.waiting ||
                        latestFicsFuture.connectionState ==
                            ConnectionState.waiting;

                    if (loadedDashboardData.value != null) {
                      final data = loadedDashboardData.value!;

                      // Determine which list to display
                      List<FicDoc> carouselFics;
                      String carouselTitle;

                      final List<FicDoc> inProgressFics =
                          data['inProgressFics'] as List<FicDoc>;
                      final List<FicDoc> unreadFics =
                          data['unreadFics'] as List<FicDoc>;
                      final List<FicDoc> latestFics =
                          data['latestFics'] as List<FicDoc>;

                      if (inProgressFics.isNotEmpty) {
                        carouselFics = inProgressFics;
                        carouselTitle = 'In-Progress Fics';
                      } else if (unreadFics.isNotEmpty) {
                        carouselFics = unreadFics;
                        carouselTitle = 'Unread Fics';
                      } else {
                        carouselFics = latestFics;
                        carouselTitle = 'Latest Added Fics';
                      }

                      return ListView(
                        children: [
                          Text(carouselTitle).paddingOnly(top: 8, left: 8),
                          FicCoverCarousel(fics: carouselFics),
                          FicDetailCard(
                            title: 'Last Fic Finished',
                            doc: data['latestFinishedFic'] as FicDoc?,
                            icon: Icons.check_circle,
                          ),
                          StatCard(
                            title: 'Words Read',
                            value: (data['totalWords'] as num).toString(),
                            icon: Icons.font_download,
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.max,
                            children: [
                              StatCard(
                                title: 'Fics Read',
                                value: (data['totalFics'] as num).toString(),
                                icon: Icons.menu_book,
                              ).expanded(),
                              StatCard(
                                title: 'Authors Read',
                                value: (data['totalAuthors'] as int).toString(),
                                icon: Icons.people,
                              ).expanded(),
                            ],
                          ),
                        ],
                      );
                    } else if (anyFutureHasError) {
                      return Center(
                        child: Text(
                          'Error: ${ficsSnapshot.error ?? totalFicsFuture.error ?? latestAddedFicFuture.error ?? latestFinishedFicFuture.error ?? inProgressFicsFuture.error ?? unreadFicsFuture.error ?? latestFicsFuture.error}',
                        ),
                      );
                    } else if (anyFutureIsLoading) {
                      // Show full screen spinner only if no data has been loaded yet
                      return const Center(child: CircularProgressIndicator());
                    } else {
                      // No data, not loading, and no error (e.g., initial empty state after first load)
                      return const Text('No data available.');
                    }
                  },
                ),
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
