import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/dashboard/widgets/stats/error_stat.dart';
import 'package:ficshelf/features/dashboard/widgets/stats/loading_stat.dart';
import 'package:ficshelf/features/dashboard/widgets/stats/stat_tile.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

class StatCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final AsyncSnapshot<int?> snapshot;
  final AsyncSnapshot<int?>? previousSnapshot;
  final String? periodDescription;
  final bool isUnlocked;
  final StatTone tone;
  final bool lead;
  final bool isTop;
  final bool isBottom;
  final bool isLeft;
  final bool isRight;

  const StatCard({
    super.key,
    required this.title,
    required this.icon,
    required this.snapshot,
    this.previousSnapshot,
    this.periodDescription,
    this.isUnlocked = true,
    this.tone = StatTone.secondary,
    this.lead = false,
    this.isTop = true,
    this.isBottom = true,
    this.isLeft = true,
    this.isRight = true,
  });

  @override
  Widget build(BuildContext context) {
    final currentValue = snapshot.data ?? 0;
    final animationStartValue = previousSnapshot?.data ?? 0;

    if (snapshot.isLoading) {
      return LoadingStat(
        title: title,
        icon: icon,
        hasSubtitle: periodDescription != null,
        isTop: isTop,
        isBottom: isBottom,
        isLeft: isLeft,
        isRight: isRight,
      );
    }

    if (snapshot.error != null) {
      return ErrorStat(
        title: title,
        isTop: isTop,
        isBottom: isBottom,
        isLeft: isLeft,
        isRight: isRight,
      );
    }

    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;
    final colors = tone.colorsOf(scheme);

    Widget? subtitleWidget;
    final previousValue = previousSnapshot?.data;
    if (previousValue != null && periodDescription != null) {
      final difference = currentValue - previousValue;
      final formattedDifference = NumberFormat.decimalPattern().format(difference.abs());

      if (difference != 0) {
        subtitleWidget = Row(
          children: [
            Icon(
              difference > 0 ? M3EIcons.arrow_upward : M3EIcons.arrow_downward,
              size: 14,
              color: colors.onContainer,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              '$formattedDifference vs $periodDescription',
              style: typeScale.bodySmall.copyWith(color: colors.onContainer),
            ).expanded(),
          ],
        );
      } else {
        subtitleWidget = Text(
          'Same as $periodDescription',
          style: typeScale.bodySmall.copyWith(color: colors.onContainer),
        );
      }

      subtitleWidget = subtitleWidget
          .animate(key: ValueKey('subtitle_$title'), target: isUnlocked ? 1 : 0)
          .fadeIn(duration: 400.ms)
          .slideY(begin: 0.2, end: 0, curve: Curves.easeOutQuad);
    }

    final value = Animate(
      key: ValueKey('value_${currentValue}_$title'),
      target: isUnlocked ? 1 : 0,
      effects: [
        CustomEffect(
          duration: 1500.ms,
          begin: animationStartValue.toDouble(),
          end: currentValue.toDouble(),
          curve: Curves.easeOut,
          builder: (context, value, child) => Text(
            NumberFormat.decimalPattern().format(value.toInt()),
            style: (lead ? typeScale.displayMedium : typeScale.headlineLarge).copyWith(
              fontWeight: .w800,
              height: 1.1,
              color: colors.onContainer,
            ),
          ),
        ),
      ],
    );

    final content = Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Text(title, style: typeScale.titleSmall.copyWith(color: colors.onContainer)),
            if (!lead) Icon(icon, size: 20, color: colors.onContainer.alphaPercent(70)),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        if (lead)
          Row(
            crossAxisAlignment: .end,
            spacing: AppSpacing.md,
            children: [value, if (subtitleWidget != null) subtitleWidget.flexible()],
          ).paddingOnly(right: 72)
        else ...[
          value,
          if (subtitleWidget != null) ...[const SizedBox(height: AppSpacing.xs), subtitleWidget],
        ],
      ],
    ).paddingAll(lead ? AppSpacing.lg : AppSpacing.md);

    return StatTile(
      tone: tone,
      sealIcon: lead ? icon : null,
      isTop: isTop,
      isBottom: isBottom,
      isLeft: isLeft,
      isRight: isRight,
      child: content,
    );
  }
}
