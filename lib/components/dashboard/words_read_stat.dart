import 'package:ficshelf/components/dashboard/dashboard_stat_card.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class WordsReadStat extends HookWidget {
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? previousStartDate;
  final DateTime? previousEndDate;
  final String? periodDescription;
  final int refreshTrigger;

  const WordsReadStat({
    super.key,
    this.startDate,
    this.endDate,
    this.previousStartDate,
    this.previousEndDate,
    this.periodDescription,
    required this.refreshTrigger,
  });

  @override
  Widget build(BuildContext context) {
    var repository = useFicRepository();
    var user = useCurrentUser();

    final totalWordsFuture = useMemoized(
      () => repository.getWordsReadCount(
        user!.id,
        startDate: startDate,
        endDate: endDate,
      ),
      [startDate, endDate, refreshTrigger],
    );

    final previousTotalWordsFuture = useMemoized(() {
      if (previousStartDate == null || previousEndDate == null) return Future.value(null);
      return repository.getWordsReadCount(
        user!.id,
        startDate: previousStartDate,
        endDate: previousEndDate,
      );
    }, [previousStartDate, previousEndDate, refreshTrigger]);

    return DashboardStatCard(
      title: 'Words Read',
      icon: Icons.font_download,
      valueFuture: totalWordsFuture,
      previousValueFuture: previousTotalWordsFuture,
      periodDescription: periodDescription,
    );
  }
}
