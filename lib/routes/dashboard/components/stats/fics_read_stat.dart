import 'package:ficshelf/routes/dashboard/components/stats/stat_card.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class FicsReadStat extends HookWidget {
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? previousStartDate;
  final DateTime? previousEndDate;
  final String? periodDescription;

  const FicsReadStat({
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

    final totalSnapshot = useStream(
      useMemoized(
        () => db.queryReadCount(startDate: startDate, endDate: endDate).watchSingleOrNull(),
        [startDate, endDate],
      ),
    );

    final previousTotalSnapshot = useStream(
      useMemoized(
        () => db
            .queryReadCount(startDate: previousStartDate, endDate: previousEndDate)
            .watchSingleOrNull(),
        [previousStartDate, previousEndDate],
      ),
    );

    return StatCard(
      title: 'Fics Read',
      icon: Icons.menu_book,
      snapshot: totalSnapshot,
      previousSnapshot: previousTotalSnapshot,
      periodDescription: periodDescription,
      isBottom: false,
      isRight: false,
    );
  }
}
