import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/components/forms/clearable_text_form_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

class DateFilterSheet extends HookWidget {
  final DateTime? initialStartDate;
  final DateTime? initialEndDate;
  final String? initialPreset;

  const DateFilterSheet({
    super.key,
    this.initialStartDate,
    this.initialEndDate,
    this.initialPreset,
  });

  @override
  Widget build(BuildContext context) {
    final startDate = useState<DateTime?>(initialStartDate);
    final endDate = useState<DateTime?>(initialEndDate);
    final preset = useState<String?>(initialPreset);

    final dateRangeController = useTextEditingController();

    useEffect(() {
      if (startDate.value != null && endDate.value != null) {
        dateRangeController.text =
            '${DateFormat("MM/dd/yyyy").format(startDate.value!)} - ${DateFormat("MM/dd/yyyy").format(endDate.value!)}';
      } else {
        dateRangeController.text = 'All Time';
      }
      return null;
    }, [startDate.value, endDate.value]);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Filter Data',
          style: context.headlineSmall,
        ).paddingOnly(top: 12, bottom: 8),
        ClearableTextFormField(
          controller: dateRangeController,
          backgroundColor: context.surfaceContainer,
          labelText: 'Date Range',
          helperText: 'Select date range',
          readOnly: true,
          enabled: preset.value == "custom",
          onTap: () async {
            final pickedRange = await showDateRangePicker(
              context: context,
              firstDate: DateTime(2000),
              lastDate: DateTime.now().add(const Duration(days: 365)),
              initialDateRange:
                  startDate.value != null && endDate.value != null
                  ? DateTimeRange(
                      start: startDate.value!,
                      end: endDate.value!,
                    )
                  : null,
              helpText: 'Select Date Range',
              saveText: 'Apply',
              cancelText: 'Cancel',
            );
            if (pickedRange != null) {
              startDate.value = pickedRange.start;
              endDate.value = pickedRange.end;
            }
          },
        ).paddingOnly(top: 8.0),
        Wrap(
          spacing: 4.0,
          runSpacing: -8,
          alignment: .center,
          children: [
            ChoiceChip(
              label: const Text("All"),
              labelStyle: context.bodySmall,
              showCheckmark: false,
              selected: preset.value == "all",
              onSelected: (selected) {
                preset.value = selected ? "all" : preset.value;
                startDate.value = null;
                endDate.value = null;
              },
            ),
            ChoiceChip(
              label: const Text("This Month"),
              labelStyle: context.bodySmall,
              showCheckmark: false,
              selected: preset.value == "month",
              onSelected: (selected) {
                preset.value = selected ? "month" : preset.value;
                var today = DateTime.now();
                startDate.value = DateTime(today.year, today.month, 1);
                endDate.value = today;
              },
            ),
            ChoiceChip(
              label: const Text("This Year"),
              labelStyle: context.bodySmall,
              showCheckmark: false,
              selected: preset.value == "year",
              onSelected: (selected) {
                preset.value = selected ? "year" : preset.value;
                var today = DateTime.now();
                startDate.value = DateTime(today.year, 1, 1);
                endDate.value = today;
              },
            ),
            ChoiceChip(
              label: const Text("Custom"),
              labelStyle: context.bodySmall,
              showCheckmark: false,
              selected: preset.value == "custom",
              onSelected: (selected) {
                preset.value = selected ? "custom" : preset.value;
              },
            ),
            ChoiceChip(
              label: const Text("Last Month"),
              labelStyle: context.bodySmall,
              showCheckmark: false,
              selected: preset.value == "lastMonth",
              onSelected: (selected) {
                preset.value = selected
                    ? "lastMonth"
                    : preset.value;
                var today = DateTime.now();
                startDate.value = DateTime(
                  today.year,
                  today.month - 1,
                  1,
                );
                endDate.value = DateTime(
                  today.year,
                  today.month,
                  1,
                ).subtract(const Duration(days: 1));
              },
            ),
            ChoiceChip(
              label: const Text("Last Year"),
              labelStyle: context.bodySmall,
              showCheckmark: false,
              selected: preset.value == "lastYear",
              onSelected: (selected) {
                preset.value = selected ? "lastYear" : preset.value;
                var today = DateTime.now();
                startDate.value = DateTime(today.year - 1, 1, 1);
                endDate.value = DateTime(
                  today.year,
                  1,
                  1,
                ).subtract(const Duration(days: 1));
              },
            ),
          ],
        ).toCenter(),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop({
                  'startDate': startDate.value,
                  'endDate': endDate.value,
                  'preset': preset.value,
                });
              },
              child: const Text('Apply'),
            ),
          ],
        ).paddingOnly(top: 16),
      ],
    ).paddingLTRB(16, 8, 16, 32);
  }
}
