import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/milestones/widgets/milestone_tile.dart';
import 'package:material_ui/material_ui.dart';

class MilestoneGrid extends StatelessWidget {
  final MilestoneStats? stats;
  final Set<String> seenIds;

  const MilestoneGrid({super.key, this.stats, this.seenIds = const {}});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const .symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 2,
        crossAxisSpacing: 2,
        childAspectRatio: 1.55,
      ),
      itemCount: kAllMilestones.length,
      itemBuilder: (context, index) => MilestoneTile(
        milestone: kAllMilestones[index],
        stats: stats,
        seenIds: seenIds,
        index: index,
      ),
    );
  }
}
