import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_3_expressive/components/buttons/enums/m3e_button_enums.dart';
import 'package:material_3_expressive/components/toggle_button_group/models/m3e_button_group_action.dart';
import 'package:material_ui/material_ui.dart';

class SingleSelectButton extends StatelessWidget {
  final String? label;
  final String? selected;
  final Map<String, String> options;
  final ValueChanged<String?> onChanged;
  final bool showSelectedIcon;
  final bool compact;
  final bool showLabel;
  final Map<String, String>? hiddenOptions;

  const SingleSelectButton({
    super.key,
    required this.label,
    required this.selected,
    required this.options,
    required this.onChanged,
    this.showSelectedIcon = false,
    this.hiddenOptions,
    this.compact = false,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final entries = [...options.entries, ...?hiddenOptions?.entries];

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      children: [
        if (showLabel) ...[
          Text(label ?? '', style: M3ETheme.of(context).typeScale.titleMedium),
          const SizedBox(height: AppSpacing.xs),
        ],
        M3EButtonGroup(
          overflow: .menu,
          overflowMenuStyle: .bottomSheet,
          spacing: 4,
          actions: [
            for (final entry in entries)
              M3EButtonGroupAction(
                label: Text(entry.value, overflow: TextOverflow.ellipsis, maxLines: 1),
                checkedIcon: showSelectedIcon ? const Icon(M3EIcons.check_rounded, size: 16) : null,
              ),
          ],
          selectedIndex: entries.indexWhere((e) => e.key == selected),
          onSelectedIndexChanged: (index) {
            if (index != null) onChanged(entries[index].key);
          },
          size: compact
              ? M3EButtonSize.custom(height: 28, hPadding: 8)
              : M3EButtonSize.custom(height: 34, hPadding: 10),
        ),
      ],
    );
  }
}
