import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/models/milestone.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

class MilestoneBanner extends StatelessWidget {
  final Milestone milestone;
  final VoidCallback onDismiss;

  const MilestoneBanner({super.key, required this.milestone, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final milestoneTone = context.semanticColors.milestone;

    return Card(
          elevation: 0,
          margin: const .symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
          color: milestoneTone.container,
          shape: RoundedRectangleBorder(borderRadius: .circular(AppRadius.lg)),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: milestoneTone.color.alphaPercent(15),
                  borderRadius: .circular(AppRadius.md),
                ),
                child: Icon(milestone.icon, color: milestoneTone.color, size: 22),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  Row(
                    children: [
                      Icon(Icons.emoji_events_outlined, size: 13, color: milestoneTone.color),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Milestone Unlocked!',
                        style: context.labelSmall?.copyWith(
                          color: milestoneTone.color,
                          fontWeight: .w600,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(milestone.title, style: context.titleSmall?.copyWith(fontWeight: .bold)),
                  Text(
                    milestone.description,
                    style: context.bodySmall?.copyWith(color: milestoneTone.onContainer),
                  ),
                ],
              ).expanded(),
              IconButton(
                icon: const Icon(Icons.close, size: 18),
                onPressed: onDismiss,
                style: IconButton.styleFrom(
                  foregroundColor: milestoneTone.onContainer,
                  visualDensity: .compact,
                ),
              ),
            ],
          ).paddingSymmetric(horizontal: AppSpacing.lg, vertical: 14),
        )
        .animate()
        .fadeIn(duration: 350.ms, curve: Curves.easeOut)
        .slideY(begin: -0.08, end: 0, duration: 350.ms, curve: Curves.easeOutCubic);
  }
}

@widgetbook.UseCase(name: 'Default', type: MilestoneBanner)
Widget buildMilestoneBannerUseCase(BuildContext context) {
  return MilestoneBanner(milestone: kAllMilestones.first, onDismiss: () {});
}
