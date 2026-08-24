import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_3_expressive/components/buttons/enums/m3e_button_enums.dart';
import 'package:material_ui/material_ui.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:flutter_animate/flutter_animate.dart';

enum StickyActionBarVariant { primary, tonal, destructive }

class StickyActionBarAction {
  final String? label;
  final IconData icon;
  final VoidCallback? onPressed;
  final StickyActionBarVariant variant;
  final Color? color;
  final int flex;

  const StickyActionBarAction({
    this.label,
    required this.icon,
    required this.onPressed,
    this.variant = StickyActionBarVariant.primary,
    this.color,
    this.flex = 1,
  });
}

class StickyActionBar extends StatelessWidget {
  final List<StickyActionBarAction> actions;
  final double spacing;
  final EdgeInsetsGeometry margin;
  final double maxWidth;

  const StickyActionBar({
    super.key,
    required this.actions,
    this.spacing = AppSpacing.sm,
    this.margin = const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
    this.maxWidth = 440,
  });

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) {
      return const SizedBox.shrink();
    }

    return SafeArea(
      bottom: true,
      minimum: margin.resolve(Directionality.of(context)),
      child: SizedBox(
        width: .infinity,
        child: Align(
          alignment: .bottomCenter,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: M3ECard(
              variant: .filled,
              color: M3ETheme.of(context).colorScheme.surface.alphaPercent(94),
              borderRadius: M3EShapes.radiusLarge,
              elevation: M3EElevation.level2,
              child: Row(
                children: actions.indexed.expand((entry) {
                  final index = entry.$1;
                  final action = entry.$2;

                  return [
                    Expanded(
                      flex: action.flex,
                      child: _StickyActionBarButton(action: action),
                    ),
                    if (index < actions.length - 1) SizedBox(width: spacing),
                  ];
                }).toList(),
              ).paddingAll(AppSpacing.xs),
            ),
          ),
        ),
      ),
    );
  }
}

class AnimatedStickyActionBar extends StatelessWidget {
  final bool visible;
  final List<StickyActionBarAction> actions;
  final double spacing;
  final EdgeInsetsGeometry margin;
  final double maxWidth;

  const AnimatedStickyActionBar({
    super.key,
    required this.visible,
    required this.actions,
    this.spacing = AppSpacing.sm,
    this.margin = const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
    this.maxWidth = 440,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: StickyActionBar(actions: actions, spacing: spacing, margin: margin, maxWidth: maxWidth)
          .animate(target: visible ? 1 : 0)
          .fadeIn(begin: 0, duration: 220.ms)
          .slideY(begin: 1.2, end: 0, duration: 420.ms, curve: Curves.easeOutBack),
    );
  }
}

class _StickyActionBarButton extends StatelessWidget {
  final StickyActionBarAction action;

  const _StickyActionBarButton({required this.action});

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    final accent =
        action.color ??
        switch (action.variant) {
          .primary => scheme.primary,
          .tonal => scheme.tertiary,
          .destructive => scheme.error,
        };

    return M3EButton.icon(
      onPressed: action.onPressed,
      icon: Icon(action.icon, size: 18),
      label: Text(action.label ?? '', maxLines: 1, overflow: .ellipsis),
      size: M3EButtonSize.custom(height: 50),
      style: switch (action.variant) {
        .tonal => M3EButtonStyle.tonal,
        _ => M3EButtonStyle.filled,
      },
      decoration: switch (action.variant) {
        .destructive => M3EButtonDecoration(
          backgroundColor: WidgetStatePropertyAll(scheme.error),
          foregroundColor: WidgetStatePropertyAll(scheme.onError),
        ),
        .tonal => M3EButtonDecoration(
          backgroundColor: WidgetStatePropertyAll(scheme.tertiaryContainer),
          foregroundColor: WidgetStatePropertyAll(scheme.onTertiaryContainer),
        ),
        _ => M3EButtonDecoration(backgroundColor: WidgetStatePropertyAll(accent)),
      },
    );
  }
}
