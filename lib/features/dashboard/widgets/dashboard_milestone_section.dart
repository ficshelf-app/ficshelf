import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/milestones/widgets/milestone_banner.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DashboardMilestoneSection extends StatelessWidget {
  const new({
    required this.milestones,
    required this.onDismiss,
    required this.onDismissAll,
    super.key,
  });
  final List<Milestone> milestones;
  final void Function(String id) onDismiss;
  final VoidCallback onDismissAll;

  @override
  Widget build(BuildContext context) {
    final active = milestones.firstOrNull;
    return Column(
      children: [
        if (milestones.length > 1)
          Align(
            alignment: Alignment.centerRight,
            child: Theme(
              data: Theme.of(context)
                  .copyWith(materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
              child: M3EButton(
                style: M3EButtonStyle.text,
                size: M3EButtonSize.xs,
                onPressed: onDismissAll,
                child: const Text('Dismiss all'),
              ),
            ).paddingOnly(right: AppSpacing.sm),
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
                  onDismiss: () => onDismiss(active.id),
                ),
        ),
      ],
    );
  }
}
