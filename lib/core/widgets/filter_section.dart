import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class FilterSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const FilterSection({super.key, required this.title, required this.icon, required this.child});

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
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Widget? leading;

  const SelectionChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.leading,
  });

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
  final T value;
  final String label;
  final Widget? leading;

  const SelectionChipOption({required this.value, required this.label, this.leading});
}

class SelectionChipGroup<T> extends StatelessWidget {
  final Iterable<SelectionChipOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final double spacing;
  final double runSpacing;

  const SelectionChipGroup({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.spacing = 6,
    this.runSpacing = 6,
  });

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
