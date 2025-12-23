import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class SingleSelectButton extends HookWidget {
  final String? label;
  final String? selected;
  final Map<String, String> options;
  final ValueChanged<String?> onChanged;
  final ButtonStyle? style;
  final bool showSelectedIcon;

  const SingleSelectButton({
    super.key,
    this.label,
    required this.selected,
    required this.options,
    required this.onChanged,
    this.style,
    this.showSelectedIcon = true,
    this.hiddenOptions,
  });

  final Map<String, String>? hiddenOptions;

  @override
  Widget build(BuildContext context) {
    final showOverflow = hiddenOptions?.isNotEmpty == true;
    final isOverflowSelected = showOverflow && hiddenOptions!.containsKey(selected);
    final effectiveSelected = isOverflowSelected ? '__overflow__' : selected;

    // Ensure the effective selection is valid (part of segments) to avoid errors
    // distinct from the external 'selected' which might be in hiddenOptions
    // If selected is not in options AND not in hiddenOptions, we might have an issue if we force selection.
    // However, SegmentedButton usually errors if selected is not in segments.
    // So we should handle that safe guard or assume 'selected' is always valid.

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: showOverflow ? .start : .stretch,
      children: [
        if (label != null) Text(label!, style: context.titleMedium),
        Container(
          height: 40,
          decoration: BoxDecoration(
            borderRadius: .circular(20),
            border: Border.all(color: context.colorScheme.outline),
          ),
          child: ClipRRect(
            borderRadius: .circular(20),
            child: IntrinsicHeight(
              child: Row(
                mainAxisSize: .min,
                crossAxisAlignment: .stretch,
                children: [
                  for (var i = 0; i < options.entries.length; i++) ...[
                    Builder(
                      builder: (context) {
                        final e = options.entries.elementAt(i);
                        final isSelected = effectiveSelected == e.key;
                        return Expanded(
                          child: Material(
                            color: isSelected
                                ? context.colorScheme.secondaryContainer
                                : Colors.transparent,
                            child: InkWell(
                              onTap: () => onChanged(e.key),
                              child: Center(
                                child: Row(
                                  mainAxisSize: .min,
                                  children: [
                                    if (isSelected && showSelectedIcon) ...[
                                      Icon(
                                        Icons.check,
                                        size: 18,
                                        color: context.colorScheme.onSecondaryContainer,
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                    Text(
                                      e.value,
                                      style: context.labelLarge?.copyWith(
                                        color: isSelected
                                            ? context.colorScheme.onSecondaryContainer
                                            : context.colorScheme.onSurface,
                                      ),
                                      overflow: .ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    if (i < options.length - 1 || showOverflow)
                      VerticalDivider(width: 1, thickness: 1, color: context.colorScheme.outline),
                  ],
                  if (showOverflow)
                    Material(
                      color: isOverflowSelected
                          ? context.colorScheme.secondaryContainer
                          : Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          // Open Bottom Sheet
                          showModalBottomSheet(
                            context: context,
                            builder: (context) {
                              return SafeArea(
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
                                      const SizedBox(height: 16),
                                      if (label != null)
                                        Text("Select $label", style: context.titleLarge),
                                      const SizedBox(height: 16),
                                      ...options.entries.map(
                                        (e) => RadioListTile<String>(
                                          title: Text(e.value),
                                          value: e.key,
                                        ),
                                      ),
                                      if (hiddenOptions != null)
                                        ...hiddenOptions!.entries.map(
                                          (e) => RadioListTile<String>(
                                            title: Text(e.value),
                                            value: e.key,
                                          ),
                                        ),
                                      const SizedBox(height: 16),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                        child: Padding(
                          padding: const .only(left: 10, right: 12),
                          child: Center(
                            child: Icon(
                              Icons.more_vert,
                              color: isOverflowSelected
                                  ? context.colorScheme.onSecondaryContainer
                                  : context.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
