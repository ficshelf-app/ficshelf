import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/dashboard/widgets/stats/error_stat.dart';
import 'package:ficshelf/features/dashboard/widgets/stats/loading_stat.dart';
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
              color: difference > 0 ? scheme.success : scheme.danger,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              difference > 0
                  ? 'Up $formattedDifference from $periodDescription'
                  : 'Down $formattedDifference from $periodDescription',
              style: typeScale.bodySmall,
            ).expanded(),
          ],
        );
      } else {
        subtitleWidget = Text('No change from $periodDescription', style: typeScale.bodySmall);
      }

      subtitleWidget = subtitleWidget
          .animate(key: ValueKey('subtitle_$title'), target: isUnlocked ? 1 : 0)
          .fadeIn(duration: 400.ms)
          .slideY(begin: 0.2, end: 0, curve: Curves.easeOutQuad);
    }

    final content = Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Text(title, style: typeScale.titleSmall.copyWith(color: scheme.onSurfaceVariant)),
            Icon(icon, size: 20, color: scheme.onSurfaceVariant.alphaPercent(59)),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Animate(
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
                style: typeScale.headlineLarge.copyWith(fontWeight: .w800, color: scheme.onSurface),
              ),
            ),
          ],
        ),
        if (subtitleWidget != null) ...[const SizedBox(height: AppSpacing.xs), subtitleWidget],
      ],
    ).paddingAll(AppSpacing.lg);

    return M3ECard(
      variant: .filled,
      elevation: 0,
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.only(
        topLeft: isTop && isLeft
            ? const Radius.circular(AppRadius.lg)
            : const Radius.circular(AppRadius.cornerJoin),
        topRight: isTop && isRight
            ? const Radius.circular(AppRadius.lg)
            : const Radius.circular(AppRadius.cornerJoin),
        bottomLeft: isBottom && isLeft
            ? const Radius.circular(AppRadius.lg)
            : const Radius.circular(AppRadius.cornerJoin),
        bottomRight: isBottom && isRight
            ? const Radius.circular(AppRadius.lg)
            : const Radius.circular(AppRadius.cornerJoin),
      ),
      child: content,
    );
  }
}
