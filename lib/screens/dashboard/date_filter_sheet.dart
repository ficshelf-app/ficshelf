import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/forms/clearable_text_form_field.dart';
import 'package:ficshelf/router.dart';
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
      } else if (preset.value == 'custom') {
        dateRangeController.text = 'Select a date range';
      } else {
        dateRangeController.text = 'All Time';
      }
      return null;
    }, [startDate.value, endDate.value, preset.value]);

    void handlePreset(String p) {
      final Map<String, dynamic> result;
      var today = DateTime.now();

      switch (p) {
        case 'all':
          result = {'startDate': null, 'endDate': null, 'preset': 'all'};
          break;
        case 'month':
          result = {
            'startDate': DateTime(today.year, today.month, 1),
            'endDate': today,
            'preset': 'month',
          };
          break;
        case 'year':
          result = {'startDate': DateTime(today.year, 1, 1), 'endDate': today, 'preset': 'year'};
          break;
        case 'lastMonth':
          result = {
            'startDate': DateTime(today.year, today.month - 1, 1),
            'endDate': DateTime(today.year, today.month, 1).subtract(const Duration(days: 1)),
            'preset': 'lastMonth',
          };
          break;
        case 'lastYear':
          result = {
            'startDate': DateTime(today.year - 1, 1, 1),
            'endDate': DateTime(today.year, 1, 1).subtract(const Duration(days: 1)),
            'preset': 'lastYear',
          };
          break;
        default:
          return;
      }
      Navigator.of(context).pop(result);
    }

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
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
          groupValue: preset.value,
          onChanged: (v) {
            if (v != null) {
              if (v == 'custom') {
                preset.value = v;
              } else {
                handlePreset(v);
              }
            }
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const RadioListTile<String>(title: Text("All"), value: "all"),
              const RadioListTile<String>(title: Text("This Month"), value: "month"),
              const RadioListTile<String>(title: Text("This Year"), value: "year"),
              const RadioListTile<String>(title: Text("Last Month"), value: "lastMonth"),
              const RadioListTile<String>(title: Text("Last Year"), value: "lastYear"),
              const RadioListTile<String>(title: Text("Custom"), value: "custom"),
              if (preset.value == 'custom')
                ClearableTextFormField(
                  controller: dateRangeController,
                  backgroundColor: context.surfaceContainer,
                  labelText: 'Date Range',
                  helperText: 'Select date range',
                  readOnly: true,
                  onTap: () async {
                    final pickedRange = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                      initialDateRange: startDate.value != null && endDate.value != null
                          ? DateTimeRange(start: startDate.value!, end: endDate.value!)
                          : null,
                      helpText: 'Select Date Range',
                      saveText: 'Apply',
                      cancelText: 'Cancel',
                    );
                    if (pickedRange != null) {
                      router.pop({
                        'startDate': pickedRange.start,
                        'endDate': pickedRange.end,
                        'preset': "custom",
                      });
                    }
                  },
                ).paddingOnly(top: 8, left: 16, right: 16, bottom: 8),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ],
    );
  }
}
