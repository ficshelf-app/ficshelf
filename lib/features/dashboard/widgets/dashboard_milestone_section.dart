import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/milestones/widgets/milestone_banner.dart';
import 'package:material_ui/material_ui.dart';

class DashboardMilestoneSection extends StatelessWidget {
  final Milestone? activeMilestone;
  final bool hasMultipleMilestones;
  final void Function(String id) onDismissMilestone;
  final VoidCallback onDismissAllMilestones;

  const DashboardMilestoneSection({
    super.key,
    required this.activeMilestone,
    required this.hasMultipleMilestones,
    required this.onDismissMilestone,
    required this.onDismissAllMilestones,
  });

  @override
  Widget build(BuildContext context) {
    final active = activeMilestone;
    return Column(
      children: [
        if (active != null && hasMultipleMilestones)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              style: TextButton.styleFrom(
                padding: const .symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
                minimumSize: .zero,
                tapTargetSize: .shrinkWrap,
                visualDensity: .compact,
                foregroundColor: context.primary,
                textStyle: context.labelMedium?.copyWith(fontWeight: .w600),
              ),
              onPressed: onDismissAllMilestones,
              child: const Text('Dismiss all'),
            ).paddingOnly(right: AppSpacing.sm, top: AppSpacing.xs),
          ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: SizeTransition(
                sizeFactor: animation,
                alignment: Alignment.topCenter,
                child: child,
              ),
            );
          },
          child: active == null
              ? const SizedBox(key: ValueKey('milestone_hidden'))
              : MilestoneBanner(
                  key: ValueKey('milestone_${active.id}'),
                  milestone: active,
                  onDismiss: () => onDismissMilestone(active.id),
                ),
        ),
      ],
    );
  }
}
