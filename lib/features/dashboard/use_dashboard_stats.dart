import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:drift/drift.dart' show Selectable;
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/utils/date_preset.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/domain/date_filter_sheet.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

typedef DashboardStatsState = ({
  String dateFilterLabel,
  String? periodDescription,
  Future<void> Function() onOpenDateFilter,
  AsyncSnapshot<int?> wordsRead,
  AsyncSnapshot<int?> wordsReadPrevious,
  AsyncSnapshot<int?> ficsRead,
  AsyncSnapshot<int?> ficsReadPrevious,
  AsyncSnapshot<int?> authorsRead,
  AsyncSnapshot<int?> authorsReadPrevious,
  bool isUnlocked,
});

DashboardStatsState useDashboardStats({DateTime? start, DateTime? end, String? preset}) {
  final context = useContext();
  final db = getIt<FicsDao>();

  final datePreset = preset ?? 'month';
  final startDate = start ?? startDateForPreset(datePreset);
  final endDate = end ?? endDateForPreset(datePreset);
  final previousStartDate = useMemoized(() => previousStartDateForPreset(datePreset), [datePreset]);
  final previousEndDate = useMemoized(() => previousEndDateForPreset(datePreset), [datePreset]);

  final dateFilterLabel = useMemoized(
    () => datePreset == 'custom'
        ? '${DateFormat.yMd().format(startDate)} - ${DateFormat.yMd().format(endDate)}'
        : labelForPreset(datePreset),
    [datePreset, startDate, endDate],
  );

  final onOpenDateFilter = useCallback(() async {
    final result = await DateFilterSheet.show(
      context: context,
      initialStartDate: startDate,
      initialEndDate: endDate,
      initialPreset: datePreset,
    );

    if (result == null || !context.mounted) return;

    final (:preset, startDate: newStart, endDate: newEnd) = result;

    unawaited(
      context.router.navigate(
        preset == 'month'
            ? DashboardRoute()
            : DashboardRoute(start: newStart, end: newEnd, preset: preset),
      ),
    );
  }, [startDate, endDate, datePreset]);

  AsyncSnapshot<int?> useStat(
    Selectable<int> Function({DateTime? startDate, DateTime? endDate}) query,
    DateTime? from,
    DateTime? to,
  ) => useStream(
    useMemoized(() => query(startDate: from, endDate: to).watchSingleOrNull(), [from, to]),
  );

  final settings = useMemoized(() => getIt<Settings>());

  return (
    dateFilterLabel: dateFilterLabel,
    periodDescription: labelForPresetPrevious(datePreset),
    onOpenDateFilter: onOpenDateFilter,
    ficsRead: useStat(db.queryReadCount, startDate, endDate),
    ficsReadPrevious: useStat(db.queryReadCount, previousStartDate, previousEndDate),
    authorsRead: useStat(db.queryUniqueAuthorCount, startDate, endDate),
    authorsReadPrevious: useStat(db.queryUniqueAuthorCount, previousStartDate, previousEndDate),
    wordsRead: useStat(db.queryWordsRead, startDate, endDate),
    wordsReadPrevious: useStat(db.queryWordsRead, previousStartDate, previousEndDate),
    isUnlocked: useValueListenable(settings.isUnlocked),
  );
}
