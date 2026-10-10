import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class MilestoneTile extends StatelessWidget {
  final Milestone milestone;
  final MilestoneStats? stats;
  final Set<String> seenIds;
  final int index;

  const MilestoneTile({
    super.key,
    required this.milestone,
    required this.stats,
    required this.seenIds,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;
    final unlocked = stats != null && milestone.isUnlocked(stats!);
    final seen = seenIds.contains(milestone.id);
    final mystery = milestone.isHidden && !unlocked;

    final isNew = unlocked && !seen;
    final isTop = index < 2;
    final isBottom = index >= kAllMilestones.length - 2;
    final isLeft = index.isEven;
    final isRight = index.isOdd;

    final radius = BorderRadius.only(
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
    );

    final (cardColor, tileIcon, iconColor, titleColor, descColor) = switch ((mystery, unlocked)) {
      (true, _) => (
        scheme.surfaceContainerLow,
        Icons.question_mark_rounded,
        scheme.onSurfaceVariant.alphaPercent(25),
        scheme.onSurfaceVariant.alphaPercent(30),
        scheme.onSurfaceVariant.alphaPercent(20),
      ),
      (false, true) => (
        scheme.primaryContainer.alphaPercent(isNew ? 100 : 70),
        milestone.icon,
        scheme.primary,
        scheme.onPrimaryContainer,
        scheme.onPrimaryContainer.alphaPercent(80),
      ),
      (false, false) => (
        scheme.surfaceContainerLow,
        Icons.lock_outline,
        scheme.onSurfaceVariant.alphaPercent(40),
        scheme.onSurfaceVariant.alphaPercent(60),
        scheme.onSurfaceVariant.alphaPercent(40),
      ),
    };

    final titleText = mystery ? '???' : milestone.title;
    final descText = mystery ? 'A secret achievement...' : milestone.description;

    return Material(
      color: cardColor,
      borderRadius: radius,
      clipBehavior: .antiAlias,
      child: Column(
        crossAxisAlignment: .start,
        mainAxisAlignment: .spaceBetween,
        children: [
          Row(
            mainAxisAlignment: .spaceBetween,
            children: [
              Icon(tileIcon, size: 20, color: iconColor),
              if (isNew)
                Container(
                  padding: const .symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: scheme.primary.alphaPercent(20),
                    borderRadius: .circular(AppRadius.sm),
                  ),
                  child: Text(
                    'NEW',
                    style: typeScale.labelSmall.copyWith(
                      color: scheme.primary,
                      fontWeight: .w700,
                      fontSize: 9,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
            ],
          ),
          Column(
            crossAxisAlignment: .start,
            children: [
              Text(
                titleText,
                style: typeScale.labelMedium.copyWith(fontWeight: .w600, color: titleColor),
                maxLines: 1,
                overflow: .ellipsis,
              ),
              Text(
                descText,
                style: typeScale.labelSmall.copyWith(color: descColor, height: 1.3),
                maxLines: 2,
                overflow: .ellipsis,
              ),
            ],
          ),
        ],
      ).paddingAll(AppSpacing.md),
    );
  }
}
