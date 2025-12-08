import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fic_tracker/components/date_filter_dialog_content.dart';
import 'package:fic_tracker/models/fic_doc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fic_tracker/components/stat_card.dart';
import 'package:fic_tracker/components/fic_detail_card.dart';

class DashboardScreen extends HookWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Default to current month: first day to today
    final DateTime now = DateTime.now();
    final DateTime firstDayOfMonth = DateTime(now.year, now.month, 1);
    final DateTime today = DateTime(now.year, now.month, now.day);

    final startDate = useState<DateTime?>(firstDayOfMonth);
    final endDate = useState<DateTime?>(today);
    final selectedPreset = useState<String>("month");

    // This useMemoized now depends on startDate and endDate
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
    }, [startDate.value, endDate.value]);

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
      }, []),
    );

    final latestFinishedFicFuture = useFuture(
      useMemoized(() {
        return FirebaseFirestore.instance
            .collection('fics')
            .where('addedBy', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
            .where('finished', isNotEqualTo: null)
            .orderBy('finished', descending: true)
            .limit(1)
            .get();
      }, []),
    );

    Future<void> showFilterDialog() async {
      final result = await showDialog<Map<String, dynamic>?>(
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
        startDate.value = result['startDate'] as DateTime?;
        endDate.value = result['endDate'] as DateTime?;
        selectedPreset.value = (result['preset'] ?? "all") as String;
      }
    }

    useEffect(
      () {
        if (ficsSnapshot.hasError) print(ficsSnapshot.error);
        if (totalFicsFuture.hasError) print(totalFicsFuture.error);
        if (latestAddedFicFuture.hasError) print(latestAddedFicFuture.error);
        if (latestFinishedFicFuture.hasError)
          print(latestFinishedFicFuture.error);

        return null;
      },
      [
        ficsSnapshot,
        totalFicsFuture,
        latestAddedFicFuture,
        latestFinishedFicFuture,
      ],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Text(
                  'Showing stats for: ',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  startDate.value == null && endDate.value == null
                      ? 'All Time'
                      : '${startDate.value?.toLocal().toString().split(' ')[0] ?? 'N/A'} - ${endDate.value?.toLocal().toString().split(' ')[0] ?? 'N/A'}',
                ),
                Spacer(),
                IconButton(
                  icon: const Icon(Icons.filter_list),
                  onPressed: showFilterDialog,
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child:
                  ficsSnapshot.connectionState == ConnectionState.waiting ||
                      totalFicsFuture.connectionState ==
                          ConnectionState.waiting ||
                      totalWordsFuture.connectionState ==
                          ConnectionState.waiting ||
                      latestAddedFicFuture.connectionState ==
                          ConnectionState.waiting ||
                      latestFinishedFicFuture.connectionState ==
                          ConnectionState.waiting
                  ? const Center(child: CircularProgressIndicator())
                  : ficsSnapshot.hasError ||
                        totalFicsFuture.hasError ||
                        latestAddedFicFuture.hasError ||
                        latestFinishedFicFuture.hasError
                  ? Center(
                      child: Text(
                        'Error: ${ficsSnapshot.error ?? totalFicsFuture.error ?? latestAddedFicFuture.error ?? latestFinishedFicFuture.error}',
                      ),
                    )
                  : ficsSnapshot.hasData &&
                        totalFicsFuture.hasData &&
                        latestAddedFicFuture.hasData &&
                        latestFinishedFicFuture.hasData
                  ? Builder(
                      builder: (context) {
                        final docs = ficsSnapshot.data!.docs;

                        // totalFics is now from aggregation
                        final totalFics = totalFicsFuture.data!.count;
                        final totalWords = totalWordsFuture.data!.getSum(
                          "words",
                        );

                        // totalAuthors still requires client-side aggregation
                        final authors = docs
                            .map((doc) => doc['author'] as String?)
                            .where((author) => author != null)
                            .toSet();
                        final totalAuthors = authors.length;

                        final latestAddedFicDoc =
                            latestAddedFicFuture.data!.docs.isNotEmpty
                            ? latestAddedFicFuture.data!.docs.first
                            : null;
                        final latestAddedFic = latestAddedFicDoc != null
                            ? FicDoc.fromJson(
                                latestAddedFicDoc.id,
                                latestAddedFicDoc.data(),
                              )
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

                        return ListView(
                          children: [
                            FicDetailCard(
                              title: 'Latest Added Fic',
                              doc: latestAddedFic,
                              icon: Icons.auto_stories,
                            ),
                            FicDetailCard(
                              title: 'Latest Finished Fic',
                              doc: latestFinishedFic,
                              icon: Icons.check_circle,
                            ),
                            StatCard(
                              title: 'Words Read',
                              value: totalWords.toString(),
                              icon: Icons.font_download,
                            ),
                            StatCard(
                              title: 'Fics Read',
                              value: totalFics.toString(),
                              icon: Icons.menu_book,
                            ),
                            StatCard(
                              title: 'Authors Read',
                              value: totalAuthors.toString(),
                              icon: Icons.people,
                            ),
                          ],
                        );
                      },
                    )
                  : const Text('No data available.'),
            ),
          ),
        ],
      ),
    );
  }
}
