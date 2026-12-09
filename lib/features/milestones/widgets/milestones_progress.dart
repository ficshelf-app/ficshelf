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
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final surface = scheme.warningSurface;
    final onSeal = scheme.onWarningSeal;
    final countStyle = typeScale.displayLarge.copyWith(
      fontWeight: AppWeight.bold,
      height: 1,
      color: scheme.onSurface,
    );

    return SealedHeader(
      color: surface,
      seal: SealBadge(
        kind: .sunny,
        color: scheme.warning,
        icon: M3EIcons.emoji_events,
        iconColor: onSeal,
        padding: const .only(top: AppSpacing.md, right: AppSpacing.md),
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
              if (reduceMotion)
                Text('$unlockedCount', style: countStyle)
              else
                TweenAnimationBuilder<int>(
                  tween: IntTween(begin: 0, end: unlockedCount),
                  duration: M3EMotion.long2,
                  curve: AppMotion.curve,
                  builder: (context, count, _) => Text('$count', style: countStyle),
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
