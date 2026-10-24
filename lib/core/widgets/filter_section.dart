import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class FilterSection extends StatelessWidget {
  const new({required this.title, required this.icon, required this.child, super.key});
  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const .all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow.alphaPercent(50),
        borderRadius: .circular(AppRadius.lg),
        border: Border.all(color: scheme.outlineVariant.alphaPercent(30)),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const .all(6),
                decoration: BoxDecoration(
                  color: scheme.tertiaryContainer.alphaPercent(50),
                  shape: .circle,
                ),
                child: Icon(icon, size: 16, color: scheme.tertiary),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                title,
                style: theme.typeScale.titleSmall.copyWith(
                  fontWeight: .bold,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );
  }
}

class SelectionChip extends StatelessWidget {
  const new({
    required this.label,
    required this.isSelected,
    required this.onTap,
    super.key,
    this.leading,
  });
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return M3EChip(
      type: M3EChipType.filter,
      selected: isSelected,
      label: label,
      leading: leading,
      onPressed: onTap,
    );
  }
}

class SelectionChipOption<T> {
  const new({required this.value, required this.label, this.leading});
  final T value;
  final String label;
  final Widget? leading;
}

class SelectionChipGroup<T> extends StatelessWidget {
  const new({
    required this.options,
    required this.selected,
    required this.onChanged,
    super.key,
    this.spacing = 6,
    this.runSpacing = 6,
  });
  final Iterable<SelectionChipOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: spacing,
      runSpacing: runSpacing,
      children: options.map((option) {
        return SelectionChip(
          label: option.label,
          leading: option.leading,
          isSelected: selected == option.value,
          onTap: () => onChanged(option.value),
        );
      }).toList(),
    );
  }
}
