import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/routes/dashboard/components/stats/error_stat.dart';
import 'package:ficshelf/routes/dashboard/components/stats/loading_stat.dart';
import 'package:ficshelf/routes/auth/biometric_gate.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

class StatCard extends HookWidget {
  final String title;
  final IconData icon;
  final AsyncSnapshot<int?> snapshot;
  final AsyncSnapshot<int?>? previousSnapshot;
  final String? periodDescription;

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
    this.isTop = true,
    this.isBottom = true,
    this.isLeft = true,
    this.isRight = true,
  });

  @override
  Widget build(BuildContext context) {
    final currentValue = snapshot.data ?? 0;
    final previousAnimatedValue = useRef<int?>(null);
    final animationStartValue = previousAnimatedValue.value ?? 0;
    int? previousValue = previousSnapshot?.data;

    final isUnlocked = BiometricGateScope.of(context);

    useEffect(() {
      if (isUnlocked) {
        previousAnimatedValue.value = currentValue;
      }

      return null;
    }, [currentValue]);

    if (snapshot.isLoading) {
      return LoadingStat(title: title, icon: icon);
    }

    if (snapshot.error != null) {
      return ErrorStat(title: title);
    }

    Widget? subtitleWidget;
    if (previousValue != null && periodDescription != null) {
      final difference = currentValue - previousValue;
      final formattedDifference = NumberFormat.decimalPattern().format(difference.abs());

      if (difference != 0) {
        subtitleWidget = Row(
          children: [
            Icon(
              difference > 0 ? Icons.arrow_upward : Icons.arrow_downward,
              size: 14,
              color: difference > 0 ? Colors.green : Colors.red,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              difference > 0
                  ? 'Up $formattedDifference from $periodDescription'
                  : 'Down $formattedDifference from $periodDescription',
              style: context.bodySmall,
            ).expanded(),
          ],
        );
      } else {
        subtitleWidget = Text('No change from $periodDescription', style: context.bodySmall);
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
            Text(title, style: context.titleSmall?.copyWith(color: context.onSurfaceVariant)),
            Icon(icon, size: AppSpacing.lg, color: context.onSurfaceVariant.alphaPercent(59)),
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
                style: GoogleFonts.inter(
                  fontSize: context.headlineSmall?.fontSize,
                  fontWeight: .w800,
                ),
              ),
            ),
          ],
        ),
        if (subtitleWidget != null) ...[const SizedBox(height: AppSpacing.xs), subtitleWidget],
      ],
    ).paddingAll(AppSpacing.lg);

    return Card(
      elevation: 0,
      margin: .zero,
      shape: RoundedRectangleBorder(
        borderRadius: .only(
          topLeft: isTop && isLeft
              ? const .circular(AppRadius.lg)
              : const .circular(AppRadius.cornerJoin),
          topRight: isTop && isRight
              ? const .circular(AppRadius.lg)
              : const .circular(AppRadius.cornerJoin),
          bottomLeft: isBottom && isLeft
              ? const .circular(AppRadius.lg)
              : const .circular(AppRadius.cornerJoin),
          bottomRight: isBottom && isRight
              ? const .circular(AppRadius.lg)
              : const .circular(AppRadius.cornerJoin),
        ),
      ),
      child: content,
    );
  }
}

@widgetbook.UseCase(name: 'Default', type: StatCard)
Widget buildStatCardUseCase(BuildContext context) {
  return const Padding(
    padding: EdgeInsets.all(16.0),
    child: StatCard(
      title: 'Total Fics',
      icon: Icons.library_books,
      snapshot: AsyncSnapshot.withData(ConnectionState.done, 124),
      previousSnapshot: AsyncSnapshot.withData(ConnectionState.done, 100),
      periodDescription: 'last month',
    ),
  );
}
