import 'package:ficshelf/components/stats/dashboard_stat_card.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class AuthorsReadStat extends HookWidget {
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? previousStartDate;
  final DateTime? previousEndDate;
  final String? periodDescription;
  final int refreshTrigger;

  const AuthorsReadStat({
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

    final distinctAuthorsFuture = useMemoized(
      () => repository.getAuthorsReadCount(
        user!.id,
        startDate: startDate,
        endDate: endDate,
      ),
      [startDate, endDate, refreshTrigger],
    );

    final previousDistinctAuthorsFuture = useMemoized(() {
      if (previousStartDate == null || previousEndDate == null) return Future.value(null);
      return repository.getAuthorsReadCount(
        user!.id,
        startDate: previousStartDate,
        endDate: previousEndDate,
      );
    }, [previousStartDate, previousEndDate, refreshTrigger]);

    return DashboardStatCard(
      title: 'Authors Read',
      icon: Icons.people,
      valueFuture: distinctAuthorsFuture,
      previousValueFuture: previousDistinctAuthorsFuture,
      periodDescription: periodDescription,
    );
  }
}
