import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class AppStateView extends StatelessWidget {
  const new({
    required this.icon,
    required this.title,
    required this.message,
    super.key,
    this.action,
    this.compact = false,
    this.isError = false,
  });

  new error({
    required String title,
    required String message,
    VoidCallback? onRetry,
    bool compact = false,
    Key? key,
  }) : this(
         key: key,
         icon: M3EIcons.error_outline_rounded,
         title: title,
         message: message,
         compact: compact,
         isError: true,
         action: onRetry == null
             ? null
             : M3EButton.icon(
                 onPressed: onRetry,
                 icon: const Icon(M3EIcons.refresh_rounded),
                 label: const Text('Try again'),
               ),
       );

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final bool compact;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final effectiveIconColor = isError ? theme.colorScheme.error : theme.colorScheme.primary;
    final titleStyle = compact ? theme.typeScale.titleMedium : theme.typeScale.headlineSmall;
    final messageStyle = compact ? theme.typeScale.bodyMedium : theme.typeScale.bodyLarge;
    final titleGap = compact ? AppSpacing.md : AppSpacing.xl;
    final isAnimated = !compact;
    final sectionGap = compact ? AppSpacing.lg : AppSpacing.xl;

    Widget content = Column(
      mainAxisAlignment: .center,
      children: [
        Icon(
              icon,
              size: compact ? AppIconSize.xl : AppIconSize.hero,
              color: effectiveIconColor.alphaPercent(50),
            )
            .animate(
              onPlay: (controller) {
                if (isAnimated) controller.repeat(reverse: true);
              },
            )
            .shimmer(duration: 2.seconds, color: effectiveIconColor.alphaPercent(16))
            .moveY(begin: -4, end: 4, duration: 2.seconds, curve: Curves.easeInOut),
        Text(
          title,
          style: titleStyle.copyWith(color: theme.colorScheme.onSurface),
          textAlign: .center,
        ).paddingOnly(top: titleGap),
        Text(
          message,
          style: messageStyle.copyWith(color: theme.colorScheme.onSurfaceVariant),
          textAlign: .center,
        ).paddingOnly(top: AppSpacing.sm).paddingHorizontal(AppSpacing.xl),
        if (action != null) action!.paddingOnly(top: sectionGap),
      ],
    );

    content = content.toCenter();
    if (isAnimated) {
      content = content
          .animate()
          .fadeIn(duration: 600.ms)
          .scale(begin: const Offset(0.9, 0.9), curve: Curves.easeOutBack);
    }

    return content;
  }
}
