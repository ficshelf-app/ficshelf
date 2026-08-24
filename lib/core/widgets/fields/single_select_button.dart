import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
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
    final showOverflow = hiddenOptions?.isNotEmpty == true;
    final entries = options.entries.toList();
    final allEntries = [...entries, if (showOverflow) ...hiddenOptions!.entries];

    void selectByKey(String? key) {
      if (key != null) {
        onChanged(key);
      }
    }

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      children: [
        if (showLabel) ...[
          Text(label ?? '', style: M3ETheme.of(context).typeScale.titleMedium),
          const SizedBox(height: AppSpacing.xs),
        ],
        Row(
          mainAxisSize: .min,
          children: [
            Flexible(
              child: M3EButtonGroup(
                actions: [
                  for (final entry in entries)
                    M3EButtonGroupAction(
                      label: Text(entry.value, overflow: TextOverflow.ellipsis),
                      checkedIcon: showSelectedIcon
                          ? const Icon(M3EIcons.check_rounded, size: 16)
                          : null,
                    ),
                ],
                selectedIndex: entries.indexWhere((e) => e.key == selected),
                onSelectedIndexChanged: (index) {
                  if (index != null) selectByKey(entries[index].key);
                },
                size: compact ? M3EButtonSize.xs : M3EButtonSize.sm,
              ),
            ),
            if (showOverflow)
              M3EIconButton(
                icon: const Icon(M3EIcons.more_vert),
                tooltip: 'More options',
                size: compact ? M3EIconButtonSize.xs : M3EIconButtonSize.sm,
                onPressed: () {
                  M3EBottomSheet.show(
                    context,
                    builder: (sheetContext) {
                      final sheetTheme = M3ETheme.of(sheetContext);
                      return M3ESurface(
                        child: Column(
                          mainAxisSize: .min,
                          crossAxisAlignment: .stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 4, 12),
                              child: Text(
                                label != null ? 'Select $label' : 'Select Option',
                                style: sheetTheme.typeScale.headlineSmall.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: sheetTheme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const .symmetric(horizontal: 16),
                              child: Column(
                                mainAxisSize: .min,
                                children: [
                                  for (final entry in allEntries)
                                    M3EButtonGroup(
                                      actions: [
                                        M3EButtonGroupAction(
                                          label: Text(
                                            entry.value,
                                            style: sheetTheme.typeScale.labelLarge.copyWith(
                                              color: sheetTheme.colorScheme.onSurface,
                                            ),
                                          ),
                                          checkedIcon: const Icon(M3EIcons.check_rounded, size: 16),
                                        ),
                                      ],
                                      selectedIndex: selected == entry.key ? 0 : null,
                                      onSelectedIndexChanged: (_) {
                                        selectByKey(entry.key);
                                        Navigator.pop(context);
                                      },
                                      direction: Axis.vertical,
                                    ).paddingOnly(bottom: AppSpacing.xs),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                        ),
                      );
                    },
                  );
                },
              ).paddingOnly(left: AppSpacing.xs),
          ],
        ),
      ],
    );
  }
}
