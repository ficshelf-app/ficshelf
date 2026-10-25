import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class BrandingHeader extends StatelessWidget {
  const new({
    super.key,
    this.title,
    this.subtitle,
    this.iconSize = 64,
    this.crossAxisAlignment = .center,
  });
  final String? title;
  final String? subtitle;
  final double iconSize;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    return Column(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Container(
              padding: .all(iconSize / 4),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.alphaPercent(20),
                shape: .circle,
              ),
              child: Icon(M3EIcons.auto_stories, size: iconSize, color: scheme.primary),
            )
            .animate(onPlay: (controller) => controller.repeat(reverse: true))
            .moveY(begin: -2, end: 2, duration: 2.seconds, curve: Curves.easeInOut)
            .animate()
            .fadeIn(duration: 600.ms)
            .scale(begin: const Offset(0.8, 0.8), curve: Curves.easeOutBack),
        const SizedBox(height: AppSpacing.lg),
        Text(
              'FicShelf',
              style: typeScale.headlineLarge.copyWith(
                fontWeight: .bold,
                color: scheme.onSurface,
                letterSpacing: -1,
              ),
            )
            .animate()
            .fadeIn(delay: 200.ms, duration: 600.ms)
            .slideX(begin: 0.1, curve: Curves.easeOut),
        if (title != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
                title!,
                style: typeScale.headlineSmall.copyWith(fontWeight: .w500, color: scheme.secondary),
              )
              .animate()
              .fadeIn(delay: 400.ms, duration: 600.ms)
              .slideX(begin: 0.1, curve: Curves.easeOut),
        ],
        if (subtitle != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            subtitle!,
            textAlign: crossAxisAlignment == .center ? .center : .start,
            style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
          ).animate().fadeIn(delay: 600.ms, duration: 600.ms),
        ],
      ],
    );
  }
}
