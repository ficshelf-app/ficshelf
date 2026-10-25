import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/scheme_colors.dart';
import 'package:ficshelf/core/widgets/sealed_header.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class MilestonesProgress extends StatelessWidget {
  const new({
    required this.unlockedCount,
    required this.totalCount,
    required this.newCount,
    super.key,
  });
  final int unlockedCount;
  final int totalCount;
  final int newCount;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    final surface = scheme.warningSurface;
    final onSeal = scheme.onWarningSeal;

    return SealedHeader(
      color: surface,
      seal: M3EShapeContainer(
        kind: M3EShapeKind.sunny,
        width: 120,
        height: 120,
        color: scheme.warning,
        child: Padding(
          padding: const .only(top: AppSpacing.md, right: AppSpacing.md),
          child: Center(
            child: Icon(M3EIcons.emoji_events, size: AppIconSize.xl, color: onSeal),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: .start,
        spacing: AppSpacing.lg,
        children: [
          Row(
            crossAxisAlignment: .baseline,
            textBaseline: .alphabetic,
            spacing: AppSpacing.sm,
            children: [
              Text(
                '$unlockedCount',
                style: typeScale.displayLarge.copyWith(
                  fontWeight: .w700,
                  height: 1,
                  color: scheme.onSurface,
                ),
              ),
              Text(
                'of $totalCount unlocked',
                style: typeScale.bodyLarge.copyWith(color: scheme.onSurface.alphaPercent(75)),
              ),
            ],
          ),
          M3EProgressIndicator.linear(
            value: totalCount == 0 ? 0 : unlockedCount / totalCount,
            color: scheme.warning,
            trackColor: scheme.onSurface.alphaPercent(15),
            semanticsLabel: 'Milestones unlocked',
          ),
          if (newCount > 0)
            Text(
              '$newCount new milestone${newCount == 1 ? '' : 's'} waiting for you',
              style: typeScale.bodyMedium.copyWith(color: scheme.onSurface),
            ),
        ],
      ),
    ).paddingLTRB(AppSpacing.sm, AppSpacing.xs, AppSpacing.sm, AppSpacing.lg);
  }
}
