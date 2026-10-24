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
    final surface = Color.alphaBlend(scheme.warning.alphaPercent(40), scheme.surfaceContainerLow);
    final onSeal = Color.lerp(scheme.warning, scheme.surface, 0.8)!;

    return Padding(
      padding: const .symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      child: M3ECard(
        variant: M3ECardVariant.filled,
        color: surface,
        padding: EdgeInsets.zero,
        child: Row(
          spacing: AppSpacing.md,
          children: [
            M3EShapeContainer(
              kind: M3EShapeKind.sunny,
              width: 52,
              height: 52,
              color: scheme.warning,
              child: Center(child: Icon(milestone.icon, color: onSeal, size: 24)),
            ),
            Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(
                  milestone.title,
                  style: typeScale.titleMedium.copyWith(fontWeight: .w700, color: scheme.onSurface),
                ),
                Text(
                  milestone.description,
                  style: typeScale.bodySmall.copyWith(color: scheme.onSurface),
                ),
              ],
            ).expanded(),
            M3EIconButton(
              icon: Icon(Icons.close, size: 18, color: scheme.onSurface),
              onPressed: onDismiss,
              variant: .standard,
            ),
          ],
        ).paddingSymmetric(horizontal: AppSpacing.lg, vertical: 14),
      ),
    );
  }
}
