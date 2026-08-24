import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class SingleSelectButton extends HookWidget {
  final String? label;
  final String? selected;
  final Map<String, String> options;
  final ValueChanged<String?> onChanged;
  final bool showSelectedIcon;
  final bool compact;
  final bool showLabel;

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

  final Map<String, String>? hiddenOptions;

  @override
  Widget build(BuildContext context) {
    final showOverflow = hiddenOptions?.isNotEmpty == true;
    final isOverflowSelected = showOverflow && hiddenOptions!.containsKey(selected);
    final effectiveSelected = isOverflowSelected ? '__overflow__' : selected;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: showOverflow ? .start : .stretch,
      children: [
        if (showLabel) Text(label!, style: context.titleMedium),
        Container(
          height: compact ? 32 : 40,
          padding: const .all(4),
          decoration: BoxDecoration(
            color: context.surfaceContainerHigh,
            borderRadius: .circular(12),
            border: .all(color: context.onSurfaceVariant.alphaPercent(31), width: 1.5),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final entries = options.entries.toList();
              final overflowWidth = compact ? 32.0 : 40.0;
              final availableWidth = constraints.maxWidth - (showOverflow ? overflowWidth : 0);
              final regularItemWidth = availableWidth / entries.length;

              int selectedIndex = entries.indexWhere((e) => e.key == effectiveSelected);
              if (showOverflow && isOverflowSelected) {
                selectedIndex = entries.length;
              }

              double indicatorLeft = 0;
              double indicatorWidth = 0;

              if (selectedIndex != -1) {
                if (showOverflow && selectedIndex == entries.length) {
                  indicatorLeft = availableWidth;
                  indicatorWidth = overflowWidth;
                } else {
                  indicatorLeft = selectedIndex * regularItemWidth;
                  indicatorWidth = regularItemWidth;
                }
              }

              return Stack(
                clipBehavior: .none,
                children: [
                  if (selectedIndex != -1)
                    AnimatedPositioned(
                      duration: 450.ms,
                      curve: Curves.easeOutBack,
                      left: indicatorLeft,
                      top: 0,
                      bottom: 0,
                      width: indicatorWidth,
                      child: Container(
                        decoration: BoxDecoration(
                          color: context.primary,
                          borderRadius: .circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: context.primary.alphaPercent(25),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      for (var i = 0; i < entries.length; i++)
                        InkWell(
                          onTap: () => onChanged(entries[i].key),
                          borderRadius: .circular(8),
                          child: Row(
                            mainAxisSize: .min,
                            children: [
                              if (effectiveSelected == entries[i].key && showSelectedIcon) ...[
                                Icon(Icons.check, size: 18, color: context.colorScheme.onPrimary),
                                const SizedBox(width: 8),
                              ],
                              Text(
                                entries[i].value,
                                style: (compact ? context.labelMedium : context.labelLarge)
                                    ?.copyWith(
                                      color: effectiveSelected == entries[i].key
                                          ? context.colorScheme.onPrimary
                                          : context.colorScheme.onSurface,
                                    ),
                                overflow: .ellipsis,
                              ),
                            ],
                          ).toCenter(),
                        ).expanded(),
                      if (showOverflow)
                        SizedBox(
                          width: overflowWidth,
                          child: InkWell(
                            onTap: () {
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
                                            label != null ? "Select $label" : "Select Option",
                                            style: sheetTheme.typeScale.headlineSmall.copyWith(
                                              fontWeight: .bold,
                                              color: sheetTheme.colorScheme.onSurface,
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 16),
                                          child: RadioGroup<String>(
                                            groupValue: selected,
                                            onChanged: (val) {
                                              if (val != null) {
                                                onChanged(val);
                                                Navigator.pop(context);
                                              }
                                            },
                                            child: Column(
                                              mainAxisSize: .min,
                                              children: [
                                                ...options.entries.map(
                                                  (e) => RadioListTile<String>(
                                                    title: Text(e.value),
                                                    value: e.key,
                                                    contentPadding: EdgeInsets.zero,
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius: .circular(12),
                                                    ),
                                                  ),
                                                ),
                                                if (hiddenOptions != null)
                                                  ...hiddenOptions!.entries.map(
                                                    (e) => RadioListTile<String>(
                                                      title: Text(e.value),
                                                      value: e.key,
                                                      contentPadding: EdgeInsets.zero,
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius: .circular(12),
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                      ],
                                    ),
                                  );
                                },
                              );
                            },
                            borderRadius: .circular(8),
                            child: Icon(
                              Icons.more_vert,
                              size: compact ? 16 : 24,
                              color: isOverflowSelected
                                  ? context.colorScheme.onPrimary
                                  : context.colorScheme.onSurface,
                            ).toCenter(),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
