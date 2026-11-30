import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DesktopScreenBanner extends HookWidget {
  const new({required this.child, super.key});

  final Widget child;

  static const double minDesktopWidth = 840;

  @override
  Widget build(BuildContext context) {
    final dismissed = useState(false);
    final showBanner = MediaQuery.sizeOf(context).width >= minDesktopWidth && !dismissed.value;

    return Column(
      children: [
        if (showBanner) _BannerBar(onDismiss: () => dismissed.value = true),
        Expanded(
          child: MediaQuery.removePadding(context: context, removeTop: showBanner, child: child),
        ),
      ],
    );
  }
}

class _BannerBar extends StatelessWidget {
  const new({required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    return M3ESurface(
      child: ColoredBox(
        color: scheme.secondaryContainer,
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: DesktopScreenBanner.minDesktopWidth),
              child: Padding(
                padding: const .symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
                child: Row(
                  spacing: AppSpacing.sm,
                  children: [
                    Icon(
                      M3EIcons.smartphone,
                      size: AppIconSize.md,
                      color: scheme.onSecondaryContainer,
                    ),
                    Expanded(
                      child: Text(
                        "FicShelf is best on a mobile screen — feel free to squish your window down if you'd like.",
                        style: typeScale.bodyMedium.copyWith(color: scheme.onSecondaryContainer),
                      ),
                    ),
                    M3EIconButton(
                      icon: Icon(
                        M3EIcons.close,
                        size: AppIconSize.md,
                        color: scheme.onSecondaryContainer,
                      ),
                      tooltip: 'Dismiss',
                      onPressed: onDismiss,
                      variant: .standard,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
