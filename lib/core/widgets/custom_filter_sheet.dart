import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_ui/material_ui.dart';

class CustomFilterSheet extends StatelessWidget {
  final String? title;
  final Widget child;
  final Widget? footer;
  final List<Widget>? actions;
  final double? maxHeight;
  final double horizontalPadding;
  final bool showHandle;

  const CustomFilterSheet({
    super.key,
    this.title,
    required this.child,
    this.footer,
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
                color: context.colorScheme.outline.alphaPercent(10),
              ),
            ).toCenter(),

          Row(
            children: [
              if (title != null)
                Text(
                  title!,
                  style: context.headlineSmall?.copyWith(
                    fontWeight: .bold,
                    color: context.onSurface,
                  ),
                ).expanded(),
              ...?actions,
            ],
          ).paddingLTRB(horizontalPadding, 8, horizontalPadding, 16),

          Flexible(
            child: child.paddingLTRB(
              horizontalPadding,
              0,
              horizontalPadding,
              footer == null ? 24 : 0,
            ),
          ),
          if (footer != null) footer!.paddingLTRB(horizontalPadding, 16, horizontalPadding, 24),
        ],
      ),
    );
  }
}

class FilterSheetPrimaryAction extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const FilterSheetPrimaryAction({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: .circular(AppRadius.lg),
        boxShadow: [
          BoxShadow(
            color: context.primary.alphaPercent(30),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          padding: const .symmetric(vertical: AppSpacing.lg),
          shape: RoundedRectangleBorder(borderRadius: .circular(AppRadius.lg)),
          textStyle: context.titleMedium?.copyWith(fontWeight: .bold),
        ),
        child: Text(label),
      ),
    );
  }
}
