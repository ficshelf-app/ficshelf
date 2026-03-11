import 'package:flutter/material.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/utils/design_tokens.dart';

enum StickyActionBarVariant { primary, tonal, destructive }

class StickyActionBarAction {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final StickyActionBarVariant variant;
  final Color? color;
  final int flex;

  const StickyActionBarAction({
    required this.label,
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
    this.margin = const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.xs,
      AppSpacing.md,
      AppSpacing.md,
    ),
    this.maxWidth = 440,
  });

  @override
  Widget build(BuildContext context) {
    final visibleActions = actions.where((action) => action.label.isNotEmpty).toList();

    if (visibleActions.isEmpty) {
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
            child: Container(
              padding: const .all(AppSpacing.xs),
              decoration: BoxDecoration(
                color: context.surface.alphaPercent(94),
                borderRadius: .circular(AppRadius.lg),
                border: Border.all(color: context.outlineVariant.alphaPercent(50)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.alphaPercent(10),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Row(
                children: visibleActions.indexed.expand((entry) {
                  final index = entry.$1;
                  final action = entry.$2;

                  return [
                    Expanded(
                      flex: action.flex,
                      child: _StickyActionBarButton(action: action),
                    ),
                    if (index < visibleActions.length - 1) SizedBox(width: spacing),
                  ];
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StickyActionBarButton extends StatelessWidget {
  final StickyActionBarAction action;

  const _StickyActionBarButton({required this.action});

  @override
  Widget build(BuildContext context) {
    final accent =
        action.color ??
        switch (action.variant) {
          .primary => context.primary,
          .tonal => context.tertiary,
          .destructive => context.error,
        };
    final backgroundColor = switch (action.variant) {
      .primary => accent,
      .tonal => accent,
      .destructive => context.errorContainer,
    };
    final foregroundColor = switch (action.variant) {
      .primary =>
        ThemeData.estimateBrightnessForColor(accent) == .dark ? Colors.white : Colors.black,
      .tonal => context.onTertiary,
      .destructive => context.error,
    };
    final borderColor = switch (action.variant) {
      .primary => accent,
      .tonal => accent,
      .destructive => context.error,
    };

    return SizedBox(
      height: 50,
      child: FilledButton.icon(
        onPressed: action.onPressed,
        style: FilledButton.styleFrom(
          elevation: 0,
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          disabledBackgroundColor: context.onSurface.alphaPercent(8),
          disabledForegroundColor: context.onSurface.alphaPercent(36),
          side: BorderSide(color: borderColor),
          padding: const .symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
          shape: RoundedRectangleBorder(borderRadius: .circular(AppRadius.md)),
          textStyle: const TextStyle(fontWeight: .w700),
        ),
        icon: Icon(action.icon, size: 18),
        label: Text(action.label, maxLines: 1, overflow: .ellipsis),
      ),
    );
  }
}
