import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';

class StatusFilterSheet extends StatelessWidget {
  final String initialValue;
  final Map<String, String> options;

  const StatusFilterSheet({
    super.key,
    required this.initialValue,
    required this.options,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 4,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            color: context.colorScheme.outline.withAlpha(128),
          ),
        ).toCenter().paddingSymmetric(vertical: 12),
        RadioGroup<String>(
          groupValue: initialValue,
          onChanged: (value) {
            if (value != null) {
              Navigator.pop(context, value);
            }
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in options.entries)
                RadioListTile<String>(title: Text(entry.value), value: entry.key),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ],
    );
  }
}
