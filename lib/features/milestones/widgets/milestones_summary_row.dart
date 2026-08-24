import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_ui/material_ui.dart';

class MilestonesSummaryRow extends StatelessWidget {
  final int unlockedCount;
  final int newCount;
  final int lockedCount;

  const MilestonesSummaryRow({
    super.key,
    required this.unlockedCount,
    required this.newCount,
    required this.lockedCount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppSpacing.sm,
      children: [
        _MilestoneSummaryTile(
          label: 'Unlocked',
          value: '$unlockedCount',
          icon: Icons.workspace_premium_rounded,
          tone: context.primary,
        ).expanded(),
        _MilestoneSummaryTile(
          label: 'New',
          value: '$newCount',
          icon: Icons.fiber_new_rounded,
          tone: context.tertiary,
        ).expanded(),
        _MilestoneSummaryTile(
          label: 'Locked',
          value: '$lockedCount',
          icon: Icons.lock_outline_rounded,
          tone: context.onSurfaceVariant,
        ).expanded(),
      ],
    ).paddingHorizontal(AppSpacing.md);
  }
}

class _MilestoneSummaryTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color tone;

  const _MilestoneSummaryTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.tone,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceContainerLow,
        borderRadius: .circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Icon(icon, size: 18, color: tone),
          const SizedBox(height: 18),
          Text(value, style: context.headlineSmall?.copyWith(fontWeight: .w700)),
          Text(label, style: context.bodySmall?.copyWith(color: context.onSurfaceVariant)),
        ],
      ).paddingAll(AppSpacing.md),
    );
  }
}
