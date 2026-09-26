import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class MilestoneBanner extends StatelessWidget {
  final Milestone milestone;
  final VoidCallback onDismiss;

  const MilestoneBanner({super.key, required this.milestone, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;

    return Padding(
      padding: const .symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      child: M3ECard(
        variant: M3ECardVariant.filled,
        color: scheme.primaryContainer,
        // The row below carries its own banner padding; the card default
        // (16 all around) would double it.
        padding: EdgeInsets.zero,
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: scheme.primary.alphaPercent(15),
                borderRadius: .circular(M3EShapes.medium),
              ),
              child: Icon(milestone.icon, color: scheme.primary, size: 22),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Row(
                  children: [
                    Icon(Icons.emoji_events_outlined, size: 13, color: scheme.primary),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      'Milestone Unlocked!',
                      style: typeScale.labelSmall.copyWith(
                        color: scheme.primary,
                        fontWeight: .w600,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  milestone.title,
                  style: typeScale.titleSmall.copyWith(
                    fontWeight: .bold,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                Text(
                  milestone.description,
                  style: typeScale.bodySmall.copyWith(color: scheme.onPrimaryContainer),
                ),
              ],
            ).expanded(),
            M3EIconButton(
              icon: Icon(Icons.close, size: 18, color: scheme.onPrimaryContainer),
              onPressed: onDismiss,
              variant: .standard,
            ),
          ],
        ).paddingSymmetric(horizontal: AppSpacing.lg, vertical: 14),
      ),
    );
  }
}
