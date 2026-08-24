import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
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
    final milestoneTone = context.semanticColors.milestone;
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

    final Color cardColor;
    if (mystery) {
      cardColor = context.surfaceContainerLow;
    } else if (unlocked) {
      cardColor = milestoneTone.container.alphaPercent(isNew ? 100 : 70);
    } else {
      cardColor = context.surfaceContainerLow;
    }

    final IconData tileIcon;
    if (mystery) {
      tileIcon = Icons.question_mark_rounded;
    } else if (unlocked) {
      tileIcon = milestone.icon;
    } else {
      tileIcon = Icons.lock_outline;
    }

    final Color iconColor;
    if (mystery) {
      iconColor = context.onSurfaceVariant.alphaPercent(25);
    } else if (unlocked) {
      iconColor = milestoneTone.color;
    } else {
      iconColor = context.onSurfaceVariant.alphaPercent(40);
    }

    final String titleText = mystery ? '???' : milestone.title;
    final String descText = mystery ? 'A secret achievement...' : milestone.description;

    final Color titleColor;
    if (mystery) {
      titleColor = context.onSurfaceVariant.alphaPercent(30);
    } else if (unlocked) {
      titleColor = milestoneTone.onContainer;
    } else {
      titleColor = context.onSurfaceVariant.alphaPercent(60);
    }

    final Color descColor;
    if (mystery) {
      descColor = context.onSurfaceVariant.alphaPercent(20);
    } else if (unlocked) {
      descColor = milestoneTone.onContainer.alphaPercent(80);
    } else {
      descColor = context.onSurfaceVariant.alphaPercent(40);
    }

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
                    color: milestoneTone.color.alphaPercent(20),
                    borderRadius: .circular(AppRadius.sm),
                  ),
                  child: Text(
                    'NEW',
                    style: context.labelSmall?.copyWith(
                      color: milestoneTone.color,
                      fontWeight: .w700,
                      fontSize: AppTypeScale.micro,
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
                style: context.labelMedium?.copyWith(fontWeight: .w600, color: titleColor),
                maxLines: 1,
                overflow: .ellipsis,
              ),
              Text(
                descText,
                style: context.labelSmall?.copyWith(color: descColor, height: 1.3),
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
