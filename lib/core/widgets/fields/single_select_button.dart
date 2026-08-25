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
        LayoutBuilder(
          builder: (context, constraints) {
            final iconTheme = M3ETheme.of(context).iconButtonTheme;
            final iconSize = compact ? M3EIconButtonSize.xs : M3EIconButtonSize.sm;
            final iconWidth = showOverflow
                ? iconTheme.visual(iconSize, M3EIconButtonWidth.defaultWidth).width
                : 0.0;
            final groupGap = showOverflow ? AppSpacing.xs : 0.0;
            final actionGap = 4.0 * (entries.isEmpty ? 0 : entries.length - 1);
            final available = constraints.maxWidth - iconWidth - groupGap - actionGap;
            final itemWidth = available / (entries.isEmpty ? 1 : entries.length);

            return Row(
              children: [
                Expanded(
                  child: M3EButtonGroup(
                    clipBehavior: Clip.none,
                    overflow: M3EButtonGroupOverflow.none,
                    spacing: 4,
                    actions: [
                      for (final entry in entries)
                        M3EButtonGroupAction(
                          label: Text(entry.value, overflow: TextOverflow.ellipsis, maxLines: 1),
                          checkedIcon: showSelectedIcon
                              ? const Icon(M3EIcons.check_rounded, size: 16)
                              : null,
                          width: itemWidth,
                        ),
                    ],
                    selectedIndex: entries.indexWhere((e) => e.key == selected),
                    onSelectedIndexChanged: (index) {
                      if (index != null) selectByKey(entries[index].key);
                    },
                    size: compact
                        ? M3EButtonSize.custom(height: 28, hPadding: 8)
                        : M3EButtonSize.custom(height: 34, hPadding: 10),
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
                          final sheetScheme = sheetTheme.colorScheme;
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
                                      color: sheetScheme.onSurface,
                                    ),
                                  ),
                                ),
                                M3ECardList(
                                  itemCount: allEntries.length,
                                  gap: AppSpacing.xxs,
                                  color: sheetScheme.surfaceContainerLow,
                                  margin: const .symmetric(horizontal: 16),
                                  padding: const .symmetric(horizontal: 16, vertical: 14),
                                  onTap: (index) {
                                    selectByKey(allEntries[index].key);
                                    Navigator.pop(context);
                                  },
                                  itemBuilder: (context, index) {
                                    final entry = allEntries[index];
                                    final isSelected = selected == entry.key;
                                    return Row(
                                      children: [
                                        Text(
                                          entry.value,
                                          style: sheetTheme.typeScale.bodyMedium.copyWith(
                                            color: isSelected
                                                ? sheetScheme.primary
                                                : sheetScheme.onSurface,
                                            fontWeight: isSelected ? .w600 : .w400,
                                          ),
                                        ).expanded(),
                                        if (isSelected)
                                          Icon(
                                            M3EIcons.check_rounded,
                                            size: 18,
                                            color: sheetScheme.primary,
                                          ),
                                      ],
                                    );
                                  },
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
            );
          },
        ),
      ],
    );
  }
}
