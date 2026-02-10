import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';

class CustomFilterSheet extends StatelessWidget {
  final String title;
  final Widget child;
  final List<Widget>? actions;
  final double? maxHeight;
  final double horizontalPadding;
  final bool showHandle;

  const CustomFilterSheet({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.maxHeight,
    this.horizontalPadding = 24.0,
    this.showHandle = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight ?? context.height * 0.85),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: const .vertical(top: .circular(28)),
      ),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          if (showHandle)
            Container(
              width: 48,
              height: 4,
              margin: const .symmetric(vertical: 12),
              decoration: BoxDecoration(
                borderRadius: .circular(2),
                color: context.colorScheme.outline.withValues(alpha: 0.1),
              ),
            ).toCenter(),

          Padding(
            padding: .fromLTRB(horizontalPadding, 8, horizontalPadding, 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: context.headlineSmall?.copyWith(
                      fontWeight: .bold,
                      color: context.onSurface,
                    ),
                  ),
                ),
                if (actions != null) ...actions!,
              ],
            ),
          ),

          Flexible(child: child.paddingLTRB(horizontalPadding, 0, horizontalPadding, 24)),
        ],
      ),
    );
  }
}
