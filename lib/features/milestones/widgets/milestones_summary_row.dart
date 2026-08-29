import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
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
    final scheme = M3ETheme.of(context).colorScheme;

    return Row(
      spacing: AppSpacing.sm,
      children: [
        _MilestoneSummaryTile(
          label: 'Unlocked',
          value: '$unlockedCount',
          icon: Icons.workspace_premium_rounded,
          tone: scheme.primary,
        ).expanded(),
        _MilestoneSummaryTile(
          label: 'New',
          value: '$newCount',
          icon: Icons.fiber_new_rounded,
          tone: scheme.tertiary,
        ).expanded(),
        _MilestoneSummaryTile(
          label: 'Locked',
          value: '$lockedCount',
          icon: Icons.lock_outline_rounded,
          tone: scheme.onSurfaceVariant,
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
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(M3EShapes.medium),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Icon(icon, size: 18, color: tone),
          const SizedBox(height: 18),
          Text(value, style: typeScale.headlineSmall.copyWith(fontWeight: .w700)),
          Text(label, style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant)),
        ],
      ).paddingAll(AppSpacing.md),
    );
  }
}
