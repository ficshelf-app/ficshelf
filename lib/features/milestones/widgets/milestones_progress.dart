import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class MilestonesProgress extends StatelessWidget {
  final int unlockedCount;
  final int totalCount;
  final int newCount;

  const MilestonesProgress({
    super.key,
    required this.unlockedCount,
    required this.totalCount,
    required this.newCount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    final surface = Color.alphaBlend(scheme.warning.alphaPercent(40), scheme.surfaceContainerLow);
    final onSeal = Color.lerp(scheme.warning, scheme.surface, 0.8)!;

    return ClipRRect(
      borderRadius: .circular(AppRadius.xl + 8),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            color: surface,
            padding: const .all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: .start,
              spacing: AppSpacing.lg,
              children: [
                Column(
                  crossAxisAlignment: .start,
                  spacing: AppSpacing.xs,
                  children: [
                    Text(
                      '$unlockedCount',
                      style: typeScale.displayLarge.copyWith(
                        fontWeight: .w800,
                        height: 1,
                        color: scheme.onSurface,
                      ),
                    ),
                    Text(
                      'of $totalCount unlocked',
                      style: typeScale.titleLarge.copyWith(
                        fontWeight: .w600,
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
                M3EProgressIndicator.linearWavy(
                  value: totalCount == 0 ? 0 : unlockedCount / totalCount,
                  color: scheme.warning,
                  trackColor: scheme.onSurface.alphaPercent(15),
                  semanticsLabel: 'Milestones unlocked',
                  semanticsValue: '$unlockedCount of $totalCount',
                ),
                if (newCount > 0)
                  Text(
                    '$newCount new milestone${newCount == 1 ? '' : 's'} waiting for you',
                    style: typeScale.bodyMedium.copyWith(color: scheme.onSurface),
                  ),
              ],
            ),
          ),
          Positioned(
            top: -24,
            right: -24,
            child: M3EShapeContainer(
              kind: M3EShapeKind.sunny,
              width: 120,
              height: 120,
              color: scheme.warning,
              child: Padding(
                padding: const .only(top: 18, right: 16),
                child: Center(child: Icon(M3EIcons.emoji_events, size: 40, color: onSeal)),
              ),
            ),
          ),
        ],
      ),
    ).paddingLTRB(AppSpacing.sm, AppSpacing.xs, AppSpacing.sm, AppSpacing.lg);
  }
}
