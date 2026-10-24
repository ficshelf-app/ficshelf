import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SingleSelectButton extends StatelessWidget {
  final String? selected;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;

  const SingleSelectButton({
    super.key,
    required this.selected,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final entries = options.entries.toList();

    return M3EButtonGroup(
      spacing: AppSpacing.xs,
      size: M3EButtonSize.custom(height: 34, hPadding: 8),
      actions: [
        for (final entry in entries)
          M3EButtonGroupAction(label: Text(entry.value, maxLines: 1, overflow: .ellipsis)),
      ],
      selectedIndex: entries.indexWhere((e) => e.key == selected),
      onSelectedIndexChanged: (index) {
        if (index != null) onChanged(entries[index].key);
      },
    );
  }
}
