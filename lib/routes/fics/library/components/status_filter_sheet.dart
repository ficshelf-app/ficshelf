import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:flutter/material.dart';

class StatusFilterSheet extends StatelessWidget {
  final ReadStatus initialValue;
  final Map<String, String> options;

  const StatusFilterSheet({super.key, required this.initialValue, required this.options});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      children: [
        Container(
          width: 48,
          height: 4,
          decoration: BoxDecoration(
            borderRadius: .circular(2),
            color: context.colorScheme.outline.withAlpha(128),
          ),
        ).toCenter().paddingSymmetric(vertical: 12),
        RadioGroup<ReadStatus>(
          groupValue: initialValue,
          onChanged: (value) {
            if (value != null) {
              Navigator.pop(context, value);
            }
          },
          child: Column(
            mainAxisSize: .min,
            children: [
              for (final entry in options.entries)
                RadioListTile<ReadStatus>(title: Text(entry.value), value: .fromValue(entry.key)),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ],
    );
  }
}
