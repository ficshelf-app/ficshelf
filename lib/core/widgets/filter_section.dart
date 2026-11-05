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
