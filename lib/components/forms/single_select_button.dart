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
  final bool compact;

  const SingleSelectButton({
    super.key,
    this.label,
    required this.selected,
    required this.options,
    required this.onChanged,
    this.style,
    this.showSelectedIcon = false,
    this.hiddenOptions,
    this.compact = false,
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
        if (label != null) Text(label!, style: context.titleMedium),
        Container(
          height: compact ? 32 : 40,
          decoration: BoxDecoration(
            borderRadius: .circular(20),
            border: .all(color: context.colorScheme.outline),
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
                                      style: (compact ? context.labelMedium : context.labelLarge)
                                          ?.copyWith(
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
                            useRootNavigator: true,
                            useSafeArea: true,
                            builder: (context) {
                              return RadioGroup<String>(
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
                                    Container(
                                      width: 48,
                                      height: 4,
                                      decoration: BoxDecoration(
                                        borderRadius: .circular(2),
                                        color: context.colorScheme.outline.withAlpha(128),
                                      ),
                                    ).toCenter().paddingSymmetric(vertical: 12),
                                    if (label != null) ...[
                                      Text("Select $label", style: context.titleLarge),
                                      const SizedBox(height: 16),
                                    ],
                                    ...options.entries.map(
                                      (e) =>
                                          RadioListTile<String>(title: Text(e.value), value: e.key),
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
