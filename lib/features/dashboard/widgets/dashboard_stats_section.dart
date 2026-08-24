import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/dashboard/widgets/stats/stat_card.dart';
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
        title: "Statistics",
        subtitle: "Based on reading activity",
        action: ActionChip(
          avatar: const Icon(Icons.calendar_today_outlined, size: 14),
          label: Text(
            dateFilterLabel,
            style: TextStyle(
              fontSize: AppTypeScale.compact,
              color: context.primary,
              overflow: .visible,
            ),
          ),
          onPressed: onOpenDateFilter,
          visualDensity: .compact,
          side: .none,
          backgroundColor: context.surface.alphaPercent(59),
        ),
      ),
      child: Column(
        spacing: AppSpacing.xxs,
        children: [
          Row(
            spacing: AppSpacing.xxs,
            children: [
              Expanded(
                child: StatCard(
                  title: 'Fics Read',
                  icon: Icons.menu_book,
                  snapshot: ficsReadSnapshot,
                  previousSnapshot: ficsReadPreviousSnapshot,
                  periodDescription: periodDescription,
                  isUnlocked: isUnlocked,
                  isTop: true,
                  isBottom: false,
                  isLeft: true,
                  isRight: false,
                ),
              ),
              Expanded(
                child: StatCard(
                  title: 'Authors Read',
                  icon: Icons.people,
                  snapshot: authorsReadSnapshot,
                  previousSnapshot: authorsReadPreviousSnapshot,
                  periodDescription: periodDescription,
                  isUnlocked: isUnlocked,
                  isTop: true,
                  isBottom: false,
                  isLeft: false,
                  isRight: true,
                ),
              ),
            ],
          ),
          StatCard(
            title: 'Words Read',
            icon: Icons.font_download,
            snapshot: wordsReadSnapshot,
            previousSnapshot: wordsReadPreviousSnapshot,
            periodDescription: periodDescription,
            isUnlocked: isUnlocked,
            isTop: false,
            isBottom: true,
            isLeft: true,
            isRight: true,
          ),
        ],
      ).paddingSymmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
    );
  }
}
