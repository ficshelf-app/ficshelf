import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:drift/drift.dart' show Selectable;
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/utils/date_preset.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/domain/date_filter_sheet.dart';
import 'package:ficshelf/features/dashboard/widgets/stats/stat_card.dart';
import 'package:ficshelf/features/dashboard/widgets/stats/stat_tile.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DashboardStatsSection extends HookWidget {
  const new({this.start, this.end, this.preset, this.category, super.key});
  final DateTime? start;
  final DateTime? end;
  final String? preset;
  final String? category;

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();

    final datePreset = preset ?? 'month';
    final startDate = start ?? startDateForPreset(datePreset);
    final endDate = end ?? endDateForPreset(datePreset);
    final previousStartDate = useMemoized(() => previousStartDateForPreset(datePreset), [
      datePreset,
    ]);
    final previousEndDate = useMemoized(() => previousEndDateForPreset(datePreset), [datePreset]);

    final dateFilterLabel = useMemoized(
      () => datePreset == 'custom'
          ? '${DateFormat.yMd().format(startDate)} - ${DateFormat.yMd().format(endDate)}'
          : labelForPreset(datePreset),
      [datePreset],
    );
    final periodDescription = labelForPresetPrevious(datePreset);

    final openDateFilter = useCallback(() async {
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
              ? DashboardRoute(category: category)
              : DashboardRoute(start: newStart, end: newEnd, preset: preset, category: category),
        ),
      );
    }, [startDate, endDate, datePreset, category]);

    AsyncSnapshot<int?> useStat(
      Selectable<int> Function({DateTime? startDate, DateTime? endDate}) query,
      DateTime? from,
      DateTime? to,
    ) => useStream(
      useMemoized(() => query(startDate: from, endDate: to).watchSingleOrNull(), [from, to]),
    );

    final ficsReadSnapshot = useStat(db.queryReadCount, startDate, endDate);
    final ficsReadPreviousSnapshot = useStat(db.queryReadCount, previousStartDate, previousEndDate);
    final authorsReadSnapshot = useStat(db.queryUniqueAuthorCount, startDate, endDate);
    final authorsReadPreviousSnapshot = useStat(
      db.queryUniqueAuthorCount,
      previousStartDate,
      previousEndDate,
    );
    final wordsReadSnapshot = useStat(db.queryWordsRead, startDate, endDate);
    final wordsReadPreviousSnapshot = useStat(
      db.queryWordsRead,
      previousStartDate,
      previousEndDate,
    );

    final settings = useMemoized(() => getIt<Settings>());
    final isUnlocked = useValueListenable(settings.isUnlocked);

    return AppSection(
      header: AppSectionHeader(
        title: 'Statistics',
        action: M3EChip(
          type: .filter,
          elevated: true,
          label: dateFilterLabel,
          leading: const Icon(M3EIcons.calendar_today),
          onPressed: openDateFilter,
        ),
      ),
      child: Column(
        spacing: AppSpacing.xxs,
        children: [
          StatCard(
            title: 'Words Read',
            icon: M3EIcons.font_download,
            snapshot: wordsReadSnapshot,
            previousSnapshot: wordsReadPreviousSnapshot,
            periodDescription: periodDescription,
            isUnlocked: isUnlocked,
            tone: .primary,
            lead: true,
            corners: const StatCorners(bottom: false),
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: .stretch,
              spacing: AppSpacing.xxs,
              children: [
                Expanded(
                  child: StatCard(
                    title: 'Fics Read',
                    icon: M3EIcons.menu_book,
                    snapshot: ficsReadSnapshot,
                    previousSnapshot: ficsReadPreviousSnapshot,
                    periodDescription: periodDescription,
                    isUnlocked: isUnlocked,
                    corners: const StatCorners(top: false, right: false),
                  ),
                ),
                Expanded(
                  child: StatCard(
                    title: 'Authors Read',
                    icon: M3EIcons.people,
                    snapshot: authorsReadSnapshot,
                    previousSnapshot: authorsReadPreviousSnapshot,
                    periodDescription: periodDescription,
                    isUnlocked: isUnlocked,
                    corners: const StatCorners(top: false, left: false),
                  ),
                ),
              ],
            ),
          ),
        ],
      ).paddingOnly(left: AppSpacing.sm, right: AppSpacing.sm, bottom: AppSpacing.xs),
    );
  }
}
