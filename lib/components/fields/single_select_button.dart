import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/modern_filter_sheet.dart';
import 'package:flutter/material.dart';

class SingleSelectButton extends StatelessWidget {
  final String? label;
  final String? selected;
  final Map<String, String> options;
  final ValueChanged<String?> onChanged;
  final ButtonStyle? style;
  final bool showSelectedIcon;
  final bool compact;
  final bool showLabel;

  const SingleSelectButton({
    super.key,
    required this.label,
    required this.selected,
    required this.options,
    required this.onChanged,
    this.style,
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
            borderRadius: .circular(12),
            border: .all(color: context.colorScheme.outline),
          ),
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
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? context.colorScheme.secondaryContainer
                                : Colors.transparent,
                            borderRadius: .circular(8),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: context.primary.withValues(alpha: 0.25),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Material(
                            color: Colors.transparent,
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
                        ),
                      );
                    },
                  ),
                ],
                if (showOverflow)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color: isOverflowSelected
                          ? context.colorScheme.secondaryContainer
                          : Colors.transparent,
                      borderRadius: .circular(8),
                      boxShadow: isOverflowSelected
                          ? [
                              BoxShadow(
                                color: context.primary.withValues(alpha: 0.25),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            useRootNavigator: true,
                            useSafeArea: true,
                            builder: (context) {
                              return ModernFilterSheet(
                                title: label != null ? "Select $label" : "Select Option",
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
                              );
                            },
                          );
                        },
                        child: Padding(
                          padding: const .only(left: 10, right: 12),
                          child: Center(
                            child: Icon(
                              Icons.more_vert,
                              size: compact ? 16 : 24,
                              color: isOverflowSelected
                                  ? context.colorScheme.onSecondaryContainer
                                  : context.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
