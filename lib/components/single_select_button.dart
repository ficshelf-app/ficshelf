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
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          ...(label == null ? [] : [Text(label!, style: context.titleMedium)]),
          SegmentedButton(
            direction: .horizontal,
            selected: {selected},
            multiSelectionEnabled: false,
            emptySelectionAllowed: false,
            showSelectedIcon: showSelectedIcon,
            style: style,
            segments: [
              for (var kv in options.entries)
                ButtonSegment(value: kv.key, label: Text(kv.value)),
            ],
            onSelectionChanged: (value) => onChanged(value.first),
          ),
        ],
      ),
    );
  }
}
