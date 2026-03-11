import 'package:ficshelf/routes/dashboard/components/stats/stat_card.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class AuthorsReadStat extends HookWidget {
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? previousStartDate;
  final DateTime? previousEndDate;
  final String? periodDescription;

  const AuthorsReadStat({
    super.key,
    this.startDate,
    this.endDate,
    this.previousStartDate,
    this.previousEndDate,
    this.periodDescription,
  });

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();

    final distinctAuthors = useStream(
      useMemoized(
        () => db.queryUniqueAuthorCount(startDate: startDate, endDate: endDate).watchSingleOrNull(),
        [startDate, endDate],
      ),
    );

    final previousDistinctAuthors = useStream(
      useMemoized(
        () => db
            .queryUniqueAuthorCount(startDate: previousStartDate, endDate: previousEndDate)
            .watchSingleOrNull(),
        [previousStartDate, previousEndDate],
      ),
    );

    return StatCard(
      title: 'Authors Read',
      icon: Icons.people,
      snapshot: distinctAuthors,
      previousSnapshot: previousDistinctAuthors,
      periodDescription: periodDescription,
      isBottom: false,
      isLeft: false,
    );
  }
}
