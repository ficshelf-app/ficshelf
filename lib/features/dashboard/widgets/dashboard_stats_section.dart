import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/app_haptics.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/word_equivalents.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/dashboard/use_dashboard_stats.dart';
import 'package:ficshelf/features/dashboard/widgets/stats/stat_card.dart';
import 'package:ficshelf/features/dashboard/widgets/stats/stat_tile.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DashboardStatsSection extends HookWidget {
  const new({this.start, this.end, this.preset, super.key});
  final DateTime? start;
  final DateTime? end;
  final String? preset;

  @override
  Widget build(BuildContext context) {
    final stats = useDashboardStats(start: start, end: end, preset: preset);
    final unit = useState(WordUnit.words);

    void cycleWordUnit() {
      AppHaptics.step();
      unit.value = unit.value.next;
    }

    final currentUnit = unit.value;

    return AppSection(
      header: AppSectionHeader(
        title: 'Statistics',
        action: M3EChip(
          type: .filter,
          elevated: true,
          label: stats.dateFilterLabel,
          leading: const Icon(M3EIcons.calendar_today),
          onPressed: stats.onOpenDateFilter,
        ),
      ),
      child: Column(
        spacing: AppSpacing.xxs,
        children: [
          StatCard(
            title: currentUnit.dashboardTitle,
            icon: M3EIcons.font_download,
            snapshot: stats.wordsRead,
            previousSnapshot: stats.wordsReadPrevious,
            periodDescription: stats.periodDescription,
            isUnlocked: stats.isUnlocked,
            tone: .primary,
            lead: true,
            corners: const StatCorners(bottom: false),
            formatValue: currentUnit == .words ? null : currentUnit.formatStatValue,
            formatDelta: currentUnit == .words ? null : currentUnit.formatStatDelta,
            onTap: cycleWordUnit,
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: .stretch,
              spacing: AppSpacing.xxs,
              children: [
                Expanded(
                  child: StatCard(
                    title: 'Fics read',
                    icon: M3EIcons.menu_book,
                    snapshot: stats.ficsRead,
                    previousSnapshot: stats.ficsReadPrevious,
                    periodDescription: stats.periodDescription,
                    isUnlocked: stats.isUnlocked,
                    corners: const StatCorners(top: false, right: false),
                  ),
                ),
                Expanded(
                  child: StatCard(
                    title: 'Authors read',
                    icon: M3EIcons.people,
                    snapshot: stats.authorsRead,
                    previousSnapshot: stats.authorsReadPrevious,
                    periodDescription: stats.periodDescription,
                    isUnlocked: stats.isUnlocked,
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
