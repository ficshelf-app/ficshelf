import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/models/milestone.dart';
import 'package:ficshelf/services/milestone_service.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class MilestoneGrid extends HookWidget {
  final MilestoneStats? stats;

  const MilestoneGrid({super.key, this.stats});

  @override
  Widget build(BuildContext context) {
    final milestoneService = useMemoized(() => getIt<MilestoneService>());

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 2,
        crossAxisSpacing: 2,
        childAspectRatio: 1.55,
      ),
      itemCount: kAllMilestones.length,
      itemBuilder: (context, index) {
        final milestone = kAllMilestones[index];
        final unlocked = stats != null && milestone.isUnlocked(stats!);
        final seen = milestoneService.isSeen(milestone.id);

        final isNew = unlocked && !seen;
        final isTop = index < 2;
        final isBottom = index >= kAllMilestones.length - 2;
        final isLeft = index.isEven;
        final isRight = index.isOdd;

        final radius = BorderRadius.only(
          topLeft: isTop && isLeft ? const Radius.circular(16) : const Radius.circular(3),
          topRight: isTop && isRight ? const Radius.circular(16) : const Radius.circular(3),
          bottomLeft: isBottom && isLeft ? const Radius.circular(16) : const Radius.circular(3),
          bottomRight: isBottom && isRight ? const Radius.circular(16) : const Radius.circular(3),
        );

        return Material(
          color: unlocked
              ? context.primaryContainer.alphaPercent(isNew ? 100 : 70)
              : context.surfaceContainerLow,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(
                      unlocked ? milestone.icon : Icons.lock_outline,
                      size: 20,
                      color: unlocked ? context.primary : context.onSurfaceVariant.alphaPercent(40),
                    ),
                    if (isNew)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: context.primary.alphaPercent(20),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'NEW',
                          style: context.labelSmall?.copyWith(
                            color: context.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 9,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      milestone.title,
                      style: context.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: unlocked
                            ? context.onPrimaryContainer
                            : context.onSurfaceVariant.alphaPercent(60),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      milestone.description,
                      style: context.labelSmall?.copyWith(
                        color: unlocked
                            ? context.onPrimaryContainer.alphaPercent(80)
                            : context.onSurfaceVariant.alphaPercent(40),
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
