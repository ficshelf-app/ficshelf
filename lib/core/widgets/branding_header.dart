import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/navigation/use_route_arrived.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/ficshelf_mark.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class BrandingHeader extends HookWidget {
  const new({super.key, this.title, this.subtitle, this.iconSize = 64});
  final String? title;
  final String? subtitle;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;
    final entranceTarget = useRouteArrived(progress: 0.1) ? 1.0 : 0.0;

    return Column(
      children: [
        Container(
              padding: .all(iconSize / 4),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.alphaPercent(20),
                shape: .circle,
              ),
              child: FicshelfMark(color: scheme.primary, size: iconSize),
            )
            .animate(onPlay: (controller) => controller.repeat(reverse: true))
            .moveY(begin: -2, end: 2, duration: 2.seconds, curve: Curves.easeInOut)
            .animate(target: entranceTarget)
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
            .animate(target: entranceTarget)
            .fadeIn(delay: 200.ms, duration: 600.ms)
            .slideX(begin: 0.1, curve: Curves.easeOut),
        if (title != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
                title!,
                style: typeScale.headlineSmall.copyWith(fontWeight: .w500, color: scheme.secondary),
              )
              .animate(target: entranceTarget)
              .fadeIn(delay: 400.ms, duration: 600.ms)
              .slideX(begin: 0.1, curve: Curves.easeOut),
        ],
        if (subtitle != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            subtitle!,
            textAlign: .center,
            style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
          ).animate(target: entranceTarget).fadeIn(delay: 600.ms, duration: 600.ms),
        ],
      ],
    );
  }
}
