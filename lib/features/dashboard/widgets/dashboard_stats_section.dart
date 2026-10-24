import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/dashboard/widgets/stats/stat_card.dart';
import 'package:ficshelf/features/dashboard/widgets/stats/stat_tile.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DashboardStatsSection extends StatelessWidget {
  final AsyncSnapshot<int?> ficsReadSnapshot;
  final AsyncSnapshot<int?>? ficsReadPreviousSnapshot;
  final AsyncSnapshot<int?> authorsReadSnapshot;
  final AsyncSnapshot<int?>? authorsReadPreviousSnapshot;
  final AsyncSnapshot<int?> wordsReadSnapshot;
  final AsyncSnapshot<int?>? wordsReadPreviousSnapshot;
  final String dateFilterLabel;
  final String? periodDescription;
  final bool isUnlocked;
  final VoidCallback onOpenDateFilter;

  const DashboardStatsSection({
    super.key,
    required this.ficsReadSnapshot,
    required this.ficsReadPreviousSnapshot,
    required this.authorsReadSnapshot,
    required this.authorsReadPreviousSnapshot,
    required this.wordsReadSnapshot,
    required this.wordsReadPreviousSnapshot,
    required this.dateFilterLabel,
    required this.periodDescription,
    required this.isUnlocked,
    required this.onOpenDateFilter,
  });

  @override
  Widget build(BuildContext context) {
    return AppSection(
      header: AppSectionHeader(
        title: 'Statistics',
        action: M3EChip(
          type: .filter,
          elevated: true,
          label: dateFilterLabel,
          leading: const Icon(M3EIcons.calendar_today),
          onPressed: onOpenDateFilter,
        ),
      ),
      child: Column(
        spacing: AppSpacing.xxs,
        children: [
          StatCard(
            title: 'Fics Read',
            icon: M3EIcons.menu_book,
            snapshot: ficsReadSnapshot,
            previousSnapshot: ficsReadPreviousSnapshot,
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
                    title: 'Authors Read',
                    icon: M3EIcons.people,
                    snapshot: authorsReadSnapshot,
                    previousSnapshot: authorsReadPreviousSnapshot,
                    periodDescription: periodDescription,
                    isUnlocked: isUnlocked,
                    tone: .tertiary,
                    corners: const StatCorners(top: false, right: false),
                  ),
                ),
                Expanded(
                  child: StatCard(
                    title: 'Words Read',
                    icon: M3EIcons.font_download,
                    snapshot: wordsReadSnapshot,
                    previousSnapshot: wordsReadPreviousSnapshot,
                    periodDescription: periodDescription,
                    isUnlocked: isUnlocked,
                    tone: .secondary,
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
