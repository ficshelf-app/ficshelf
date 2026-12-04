import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/reading_column.dart';
import 'package:ficshelf/features/dashboard/use_dashboard_controller.dart';
import 'package:ficshelf/features/dashboard/widgets/dashboard_milestones_card.dart';
import 'package:ficshelf/features/dashboard/widgets/dashboard_shelves_section.dart';
import 'package:ficshelf/features/dashboard/widgets/discovery_section.dart';
import 'package:ficshelf/features/dashboard/widgets/quick_update_section.dart';
import 'package:material_ui/material_ui.dart';

class DashboardColumns extends StatelessWidget {
  const new({
    required this.banners,
    required this.reading,
    required this.stats,
    required this.shelves,
    required this.milestoneProgress,
    this.onViewAllReading,
    super.key,
  });

  final List<Widget> banners;
  final List<Fic> reading;
  final Widget stats;
  final List<ShelfWithStats> shelves;
  final MilestoneProgress? milestoneProgress;
  final VoidCallback? onViewAllReading;

  @override
  Widget build(BuildContext context) {
    final readingColumn = reading.isEmpty
        ? null
        : AppSection(
            header: AppSectionHeader(
              title: 'Currently reading',
              onViewAll: reading.length <= 5 ? null : onViewAllReading,
            ),
            child: Column(
              spacing: AppSpacing.xs,
              children: [
                for (final fic in reading.take(5))
                  QuickUpdateSection(key: ValueKey(fic.id), fic: fic),
              ],
            ).paddingSymmetric(horizontal: AppSpacing.xs),
          );
    final shelvesSection = shelves.isEmpty ? null : DashboardShelvesSection(shelves);
    final milestonesCard = switch (milestoneProgress) {
      final progress? => DashboardMilestonesCard(progress),
      null => null,
    };
    Widget scroll(List<Widget> children) => SingleChildScrollView(
      padding: .only(bottom: AppChrome.shellScrollClearance(context)),
      child: Column(crossAxisAlignment: .stretch, spacing: AppSpacing.md, children: children),
    );

    return ReadingColumn(
      maxWidth: 1440,
      child: Padding(
        padding: const .symmetric(horizontal: AppSpacing.sm),
        child: Column(
          children: [
            ...banners,
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final threeCols = readingColumn != null && constraints.maxWidth >= 1140;
                  return Row(
                    crossAxisAlignment: .start,
                    spacing: AppSpacing.sm,
                    children: [
                      Expanded(
                        child: scroll([
                          ?readingColumn,
                          if (!threeCols) ...[stats, ?milestonesCard],
                          ?shelvesSection,
                        ]),
                      ),
                      if (threeCols) Expanded(child: scroll([stats, ?milestonesCard])),
                      Expanded(child: scroll([const DiscoverySection(split: true)])),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
