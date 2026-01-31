import 'package:ficshelf/routes/dashboard/components/stats/dashboard_stat_card.dart';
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

    useEffect(() {
      debugPrint("Words read stat: $startDate - $endDate");
      debugPrint("Words read stat: ${startDate?.toUtc()} - ${endDate?.toUtc()}");
      return null;
    }, [startDate, endDate]);

    final totalWordsSnapshot = useStream(
      useMemoized(
        () => db.getWordsRead(startDate: startDate, endDate: endDate).watchSingleOrNull(),
        [startDate, endDate],
      ),
    );

    final previousTotalWordsSnapshot = useStream(
      useMemoized(
        () => db
            .getWordsRead(startDate: previousStartDate, endDate: previousEndDate)
            .watchSingleOrNull(),
        [previousStartDate, previousEndDate],
      ),
    );

    return DashboardStatCard(
      title: 'Words Read',
      icon: Icons.font_download,
      snapshot: totalWordsSnapshot,
      previousSnapshot: previousTotalWordsSnapshot,
      periodDescription: periodDescription,
    );
  }
}
