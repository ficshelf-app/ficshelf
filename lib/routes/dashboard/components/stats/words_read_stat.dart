import 'package:ficshelf/routes/dashboard/components/stats/stat_card.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class WordsReadStat extends HookWidget {
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? previousStartDate;
  final DateTime? previousEndDate;
  final String? periodDescription;

  const WordsReadStat({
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

    final totalWordsSnapshot = useStream(
      useMemoized(
        () => db.queryWordsRead(startDate: startDate, endDate: endDate).watchSingleOrNull(),
        [startDate, endDate],
      ),
    );

    final previousTotalWordsSnapshot = useStream(
      useMemoized(
        () => db
            .queryWordsRead(startDate: previousStartDate, endDate: previousEndDate)
            .watchSingleOrNull(),
        [previousStartDate, previousEndDate],
      ),
    );

    return StatCard(
      title: 'Words Read',
      icon: Icons.font_download,
      snapshot: totalWordsSnapshot,
      previousSnapshot: previousTotalWordsSnapshot,
      periodDescription: periodDescription,
      isTop: false,
    );
  }
}
