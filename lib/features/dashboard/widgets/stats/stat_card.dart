import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/features/dashboard/widgets/stats/stat_tile.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class StatCard extends StatelessWidget {
  const new({
    required this.title,
    required this.icon,
    required this.snapshot,
    super.key,
    this.previousSnapshot,
    this.periodDescription,
    this.isUnlocked = true,
    this.tone = StatTone.secondary,
    this.lead = false,
    this.corners = const StatCorners(),
    this.formatValue,
    this.formatDelta,
    this.onTap,
  });
  final String title;
  final IconData icon;
  final AsyncSnapshot<int?> snapshot;
  final AsyncSnapshot<int?>? previousSnapshot;
  final String? periodDescription;
  final bool isUnlocked;
  final StatTone tone;
  final bool lead;
  final StatCorners corners;
  final String Function(int value)? formatValue;
  final String Function(int delta)? formatDelta;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;
    final colors = tone.colorsOf(scheme);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final valueStyle = (lead ? typeScale.displayMedium : typeScale.headlineLarge).copyWith(
      fontWeight: AppWeight.display,
      height: 1.1,
      color: colors.onContainer,
    );

    final currentValue = snapshot.data ?? 0;
    final animationStartValue = previousSnapshot?.data ?? 0;
    final hasError = !snapshot.isLoading && snapshot.error != null;

    final Widget value;
    Widget? subtitleWidget;

    if (snapshot.isLoading) {
      value = const CustomShimmer(height: 32, width: 80);
      if (periodDescription != null) subtitleWidget = const CustomShimmer(height: 12, width: 120);
    } else if (hasError) {
      value = Text('—', style: valueStyle);
      subtitleWidget = Text(
        'Unavailable',
        style: typeScale.bodySmall.copyWith(color: colors.onContainer),
      );
    } else {
      final formatter = formatValue;
      value = formatter == null
          ? Animate(
              key: ValueKey('value_${currentValue}_$title'),
              target: isUnlocked ? 1 : 0,
              effects: [
                CustomEffect(
                  duration: 1500.ms,
                  begin: animationStartValue.toDouble(),
                  end: currentValue.toDouble(),
                  curve: Curves.easeOut,
                  builder: (context, value, child) =>
                      Text(NumberFormat.decimalPattern().format(value.toInt()), style: valueStyle),
                ),
              ],
            )
          : AnimatedSwitcher(
              duration: disableAnimations ? Duration.zero : AppMotion.short,
              switchInCurve: AppMotion.curve,
              layoutBuilder: (currentChild, previousChildren) =>
                  Stack(alignment: .centerLeft, children: [...previousChildren, ?currentChild]),
              child: Text(
                formatter(currentValue),
                key: ValueKey('formatted_${title}_$currentValue'),
                style: valueStyle,
              ),
            );

      final previousValue = previousSnapshot?.data;
      if (previousValue != null && periodDescription != null) {
        final difference = currentValue - previousValue;
        final formattedDifference =
            formatDelta?.call(difference.abs()) ??
            NumberFormat.decimalPattern().format(difference.abs());

        if (difference != 0) {
          subtitleWidget = Row(
            children: [
              Icon(
                difference > 0 ? M3EIcons.arrow_upward : M3EIcons.arrow_downward,
                size: AppIconSize.sm,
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
    }

    final shownIcon = hasError ? M3EIcons.error_outline : icon;
    final trailingIconColor = hasError ? scheme.error : colors.onContainer.alphaPercent(70);

    final content = Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Text(title, style: typeScale.titleSmall.copyWith(color: colors.onContainer)),
            if (!lead) Icon(shownIcon, size: AppIconSize.md, color: trailingIconColor),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        value,
        if (subtitleWidget != null) ...[const SizedBox(height: AppSpacing.xs), subtitleWidget],
      ],
    ).paddingAll(lead ? AppSpacing.lg : AppSpacing.md);

    return StatTile(
      tone: tone,
      sealIcon: lead ? shownIcon : null,
      corners: corners,
      onTap: onTap,
      child: content,
    );
  }
}
