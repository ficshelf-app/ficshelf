import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/model/fic_status.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/features/wrapped/wrapped_deck.dart';
import 'package:ficshelf/features/wrapped/wrapped_stats.dart';

extension WrappedStatsQuery on Database {
  /// Years, newest first, with enough finished fics for a Wrapped.
  Future<List<int>> wrappedYears() async {
    final finishedAt = fics.finishedAt;
    final rows =
        await (selectOnly(fics)
              ..addColumns([finishedAt])
              ..where(
                fics.isDeleted.equals(false) &
                    fics.readStatus.equals(ReadStatus.finished.value) &
                    finishedAt.isNotNull(),
              ))
            .get();
    final counts = <int, int>{};
    for (final row in rows) {
      counts.update(row.read(finishedAt)!.toLocal().year, (n) => n + 1, ifAbsent: () => 1);
    }
    return [
      for (final MapEntry(key: year, value: count) in counts.entries)
        if (count >= kWrappedMinimumFics) year,
    ]..sort((a, b) => b.compareTo(a));
  }

  Future<WrappedStats> loadWrappedStats(int year) async {
    final start = DateTime(year).toUtc();
    final end = DateTime(year + 1).toUtc();
    Expression<bool> inYear(GeneratedColumn<DateTime> column) =>
        column.isBiggerOrEqualValue(start) & column.isSmallerThanValue(end);

    SimpleSelectStatement<$FicsTable, Fic> liveFics(ReadStatus status) =>
        select(fics)..where((f) => f.isDeleted.equals(false) & f.readStatus.equals(status.value));

    final finished =
        await (liveFics(.finished)
              ..where((f) => inYear(f.finishedAt))
              ..orderBy([(f) => OrderingTerm.asc(f.finishedAt)]))
            .get();
    final abandoned = await (liveFics(.abandoned)..where((f) => inYear(f.modifiedAt))).get();
    final caughtUpWips =
        await (select(fics)..where(
              (f) =>
                  f.isDeleted.equals(false) &
                  f.status.equals(FicStatus.ongoing.value) &
                  f.readStatus.isIn([ReadStatus.reading.value, ReadStatus.finished.value]) &
                  f.readChapter.isBiggerOrEqual(f.chapters),
            ))
            .get();
    final unlocks = await (select(milestoneUnlocks)..where((u) => inYear(u.unlockedAt))).get();

    return WrappedStats(
      year: year,
      finished: finished,
      abandoned: abandoned,
      caughtUpWips: caughtUpWips,
      unlocks: unlocks,
    );
  }
}
