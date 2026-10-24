import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class FilterSection extends StatelessWidget {
  const new({required this.title, required this.child, super.key});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        AppSectionHeader(title: title),
        child.paddingSymmetric(horizontal: AppSpacing.lg),
      ],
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
    this.spacing = AppSpacing.sm,
    this.runSpacing = AppSpacing.sm,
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
