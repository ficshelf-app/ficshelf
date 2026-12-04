import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SelectionChipOption<T> {
  const new({required this.value, required this.label});
  final T value;
  final String label;
}

class SelectionChipGroup<T> extends StatelessWidget {
  const new({required this.options, required this.selected, required this.onChanged, super.key});
  final Iterable<SelectionChipOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final option in options)
          M3EChip(
            type: .filter,
            selected: selected == option.value,
            label: option.label,
            onPressed: () => onChanged(option.value),
          ),
      ],
    );
  }
}
