import 'package:ficshelf/components/custom/custom_filter_sheet.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:flutter/material.dart';

class StatusFilterSheet extends StatelessWidget {
  final ReadStatus initialValue;
  final Map<String, String> options;

  const StatusFilterSheet({super.key, required this.initialValue, required this.options});

  @override
  Widget build(BuildContext context) {
    return CustomFilterSheet(
      title: 'Filter by Reading Status',
      child: RadioGroup<ReadStatus>(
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
              RadioListTile<ReadStatus>(
                title: Text(entry.value),
                value: ReadStatus.fromValue(entry.key),
                contentPadding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(borderRadius: .circular(12)),
              ),
          ],
        ),
      ),
    );
  }
}
