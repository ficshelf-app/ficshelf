import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/models/milestone.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class MilestoneBanner extends StatelessWidget {
  final Milestone milestone;
  final VoidCallback onDismiss;

  const MilestoneBanner({super.key, required this.milestone, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Card(
          elevation: 0,
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          color: context.primaryContainer,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: context.primary.alphaPercent(15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(milestone.icon, color: context.primary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.emoji_events_outlined, size: 13, color: context.primary),
                          const SizedBox(width: 4),
                          Text(
                            'Milestone Unlocked!',
                            style: context.labelSmall?.copyWith(
                              color: context.primary,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        milestone.title,
                        style: context.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        milestone.description,
                        style: context.bodySmall?.copyWith(color: context.onPrimaryContainer),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: onDismiss,
                  style: IconButton.styleFrom(
                    foregroundColor: context.onPrimaryContainer,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 350.ms, curve: Curves.easeOut)
        .slideY(begin: -0.08, end: 0, duration: 350.ms, curve: Curves.easeOutCubic);
  }
}
