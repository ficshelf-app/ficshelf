import 'package:drift/drift.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/routes/dashboard/components/stats/stat_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

typedef StatQuery = Selectable<int> Function(FicsDao db, {DateTime? startDate, DateTime? endDate});

class AggregateStatCard extends HookWidget {
  final String title;
  final IconData icon;
  final StatQuery query;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? previousStartDate;
  final DateTime? previousEndDate;
  final String? periodDescription;
  final bool isTop;
  final bool isBottom;
  final bool isLeft;
  final bool isRight;

  const AggregateStatCard({
    super.key,
    required this.title,
    required this.icon,
    required this.query,
    this.startDate,
    this.endDate,
    this.previousStartDate,
    this.previousEndDate,
    this.periodDescription,
    this.isTop = true,
    this.isBottom = true,
    this.isLeft = true,
    this.isRight = true,
  });

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();

    final snapshot = useStream(
      useMemoized(() => query(db, startDate: startDate, endDate: endDate).watchSingleOrNull(), [
        startDate,
        endDate,
      ]),
    );
    final previousSnapshot = useStream(
      useMemoized(
        () => query(db, startDate: previousStartDate, endDate: previousEndDate).watchSingleOrNull(),
        [previousStartDate, previousEndDate],
      ),
    );

    return StatCard(
      title: title,
      icon: icon,
      snapshot: snapshot,
      previousSnapshot: previousSnapshot,
      periodDescription: periodDescription,
      isTop: isTop,
      isBottom: isBottom,
      isLeft: isLeft,
      isRight: isRight,
    );
  }
}
