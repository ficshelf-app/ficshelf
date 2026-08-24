import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

class AppStateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final Color? iconColor;
  final bool animated;

  const AppStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.iconColor,
    this.animated = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final effectiveIconColor = iconColor ?? theme.colorScheme.primary;

    Widget content = Column(
      mainAxisAlignment: .center,
      children: [
        Icon(icon, size: 120, color: effectiveIconColor.alphaPercent(50))
            .animate(
              onPlay: (controller) {
                if (animated) controller.repeat(reverse: true);
              },
            )
            .shimmer(duration: 2.seconds, color: effectiveIconColor.alphaPercent(16))
            .moveY(begin: -4, end: 4, duration: 2.seconds, curve: Curves.easeInOut),
        Text(
          title,
          style: theme.typeScale.headlineSmall.copyWith(color: theme.colorScheme.onSurface),
          textAlign: .center,
        ).paddingOnly(top: AppSpacing.xl),
        Text(
          message,
          style: theme.typeScale.bodyLarge.copyWith(color: theme.colorScheme.onSurfaceVariant),
          textAlign: .center,
        ).paddingOnly(top: AppSpacing.sm).paddingHorizontal(AppSpacing.xl),
        if (action != null) action!.paddingOnly(top: AppSpacing.xl),
      ],
    );

    content = content.toCenter();
    if (animated) {
      content = content
          .animate()
          .fadeIn(duration: 600.ms)
          .scale(begin: const Offset(0.9, 0.9), curve: Curves.easeOutBack);
    }

    return content;
  }
}
