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
    final scheme = theme.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final titleStyle = compact ? theme.typeScale.titleMedium : theme.typeScale.headlineSmall;
    final messageStyle = compact ? theme.typeScale.bodyMedium : theme.typeScale.bodyLarge;
    final titleGap = compact ? AppSpacing.md : AppSpacing.xl;
    final isAnimated = !compact && !reduceMotion;
    final sectionGap = compact ? AppSpacing.lg : AppSpacing.xl;

    final badgeColor = isError
        ? scheme.errorContainer
        : Color.alphaBlend(scheme.primary.alphaPercent(10), scheme.surfaceContainerHigh);
    final badgeIconColor = isError ? scheme.onErrorContainer : scheme.primary;
    final badgeSize = compact ? 64.0 : 104.0;
    final iconSize = compact ? 28.0 : 48.0;

    Widget badge = M3EShapeContainer(
      kind: isError ? .puffy : .clover4Leaf,
      width: badgeSize,
      height: badgeSize,
      color: badgeColor,
      child: Center(
        child: Icon(icon, size: iconSize, color: badgeIconColor),
      ),
    );

    if (isAnimated) {
      badge = badge
          .animate(onPlay: (controller) => controller.repeat(reverse: true))
          .moveY(begin: -3, end: 3, duration: 2400.ms, curve: Curves.easeInOutSine);
    }

    Widget content = Column(
      mainAxisAlignment: .center,
      children: [
        badge,
        Text(
          title,
          style: titleStyle.copyWith(color: scheme.onSurface),
          textAlign: .center,
        ).paddingOnly(top: titleGap),
        Text(
          message,
          style: messageStyle.copyWith(color: scheme.onSurfaceVariant),
          textAlign: .center,
        ).paddingOnly(top: AppSpacing.sm).paddingHorizontal(AppSpacing.xl),
        if (action != null) action!.paddingOnly(top: sectionGap),
      ],
    );

    content = content.toCenter();
    if (isAnimated) {
      content = content
          .animate()
          .fadeIn(duration: AppMotion.medium)
          .scale(begin: const Offset(0.92, 0.92), curve: AppMotion.curve);
    }

    return content;
  }
}
