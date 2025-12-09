import 'dart:math';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/components/clearable_text_form_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

class DateFilterDialogContent extends HookWidget {
  final DateTime? initialStartDate;
  final DateTime? initialEndDate;
  final String? initialPreset;

  const DateFilterDialogContent({
    super.key,
    this.initialStartDate,
    this.initialEndDate,
    this.initialPreset,
  });

  @override
  Widget build(BuildContext context) {
    final dialogStartDate = useState<DateTime?>(initialStartDate);
    final dialogEndDate = useState<DateTime?>(initialEndDate);
    final dialogPreset = useState<String?>(initialPreset);

    final dateRangeController = useTextEditingController();

    useEffect(() {
      if (dialogStartDate.value != null && dialogEndDate.value != null) {
        dateRangeController.text =
            '${DateFormat("MM/dd/yyyy").format(dialogStartDate.value!)} - ${DateFormat("MM/dd/yyyy").format(dialogEndDate.value!)}';
      } else {
        dateRangeController.text = 'All Time';
      }
      return null;
    }, [dialogStartDate.value, dialogEndDate.value]);

    return AlertDialog(
      insetPadding: EdgeInsets.symmetric(horizontal: 16),
      title: const Text('Filter Data'),
      content: SizedBox(
        width: min(MediaQuery.of(context).size.width - 32, 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: ClearableTextFormField(
                controller: dateRangeController,
                backgroundColor: context.surfaceContainer,
                labelText: 'Date Range',
                helperText: 'Select date range',
                readOnly: true,
                enabled: dialogPreset.value == "custom",
                onTap: () async {
                  final pickedRange = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    initialDateRange:
                        dialogStartDate.value != null &&
                            dialogEndDate.value != null
                        ? DateTimeRange(
                            start: dialogStartDate.value!,
                            end: dialogEndDate.value!,
                          )
                        : null,
                    helpText: 'Select Date Range',
                    saveText: 'Apply',
                    cancelText: 'Cancel',
                  );
                  if (pickedRange != null) {
                    dialogStartDate.value = pickedRange.start;
                    dialogEndDate.value = pickedRange.end;
                  }
                },
              ),
            ),
            Wrap(
              spacing: 4.0,
              runSpacing: -8,
              alignment: .center,
              children: [
                ChoiceChip(
                  label: Text("All"),
                  labelStyle: context.bodySmall,
                  showCheckmark: false,
                  selected: dialogPreset.value == "all",
                  onSelected: (selected) {
                    dialogPreset.value = selected ? "all" : dialogPreset.value;
                    dialogStartDate.value = null;
                    dialogEndDate.value = null;
                  },
                ),
                ChoiceChip(
                  label: Text("This Month"),
                  labelStyle: context.bodySmall,
                  showCheckmark: false,
                  selected: dialogPreset.value == "month",
                  onSelected: (selected) {
                    dialogPreset.value = selected
                        ? "month"
                        : dialogPreset.value;
                    var today = DateTime.now();
                    dialogStartDate.value = DateTime(
                      today.year,
                      today.month,
                      1,
                    );
                    dialogEndDate.value = today;
                  },
                ),
                ChoiceChip(
                  label: Text("This Year"),
                  labelStyle: context.bodySmall,
                  showCheckmark: false,
                  selected: dialogPreset.value == "year",
                  onSelected: (selected) {
                    dialogPreset.value = selected ? "year" : dialogPreset.value;
                    var today = DateTime.now();
                    dialogStartDate.value = DateTime(today.year, 1, 1);
                    dialogEndDate.value = today;
                  },
                ),
                ChoiceChip(
                  label: Text("Custom"),
                  labelStyle: context.bodySmall,
                  showCheckmark: false,
                  selected: dialogPreset.value == "custom",
                  onSelected: (selected) {
                    dialogPreset.value = selected
                        ? "custom"
                        : dialogPreset.value;
                  },
                ),
                ChoiceChip(
                  label: Text("Last Month"),
                  labelStyle: context.bodySmall,
                  showCheckmark: false,
                  selected: dialogPreset.value == "lastMonth",
                  onSelected: (selected) {
                    dialogPreset.value = selected
                        ? "lastMonth"
                        : dialogPreset.value;
                    var today = DateTime.now();
                    dialogStartDate.value = DateTime(
                      today.year,
                      today.month - 1,
                      1,
                    );
                    dialogEndDate.value = DateTime(
                      today.year,
                      today.month,
                      1,
                    ).subtract(const Duration(days: 1));
                  },
                ),
                ChoiceChip(
                  label: Text("Last Year"),
                  labelStyle: context.bodySmall,
                  showCheckmark: false,
                  selected: dialogPreset.value == "lastYear",
                  onSelected: (selected) {
                    dialogPreset.value = selected
                        ? "lastYear"
                        : dialogPreset.value;
                    var today = DateTime.now();
                    dialogStartDate.value = DateTime(today.year - 1, 1, 1);
                    dialogEndDate.value = DateTime(
                      today.year,
                      1,
                      1,
                    ).subtract(const Duration(days: 1));
                  },
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop({
              'startDate': dialogStartDate.value,
              'endDate': dialogEndDate.value,
              'allTimeSelected': false,
            });
          },
          child: const Text('Apply'),
        ),
      ],
    );
  }
}
