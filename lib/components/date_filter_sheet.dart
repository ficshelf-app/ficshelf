import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/fields/clearable_text_form_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

enum DateFilterPreset {
  all('all', 'All Time'),
  month('month', 'This Month'),
  year('year', 'This Year'),
  lastMonth('lastMonth', 'Last Month'),
  lastYear('lastYear', 'Last Year'),
  custom('custom', 'Custom');

  final String value;
  final String label;
  const DateFilterPreset(this.value, this.label);

  static DateFilterPreset fromValue(String? value) {
    return DateFilterPreset.values.firstWhere((e) => e.value == value, orElse: () => .all);
  }

  @override
  String toString() => value;
}

class DateFilterSheet extends HookWidget {
  final DateTime? initialStartDate;
  final DateTime? initialEndDate;
  final DateFilterPreset? initialPreset;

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
    final preset = useState<DateFilterPreset?>(initialPreset);

    final dateRangeController = useTextEditingController();

    useEffect(() {
      if (startDate.value != null && endDate.value != null) {
        dateRangeController.text =
            '${DateFormat("MM/dd/yyyy").format(startDate.value!)} - ${DateFormat("MM/dd/yyyy").format(endDate.value!)}';
      } else if (preset.value == .custom) {
        dateRangeController.text = 'Select a date range';
      } else {
        dateRangeController.text = 'All Time';
      }
      return null;
    }, [startDate.value, endDate.value, preset.value]);

    void handlePreset(DateFilterPreset p) {
      final Map<String, dynamic> result;
      DateTime today = .now();

      switch (p) {
        case .all:
          result = {'startDate': null, 'endDate': null, 'preset': DateFilterPreset.all};
          break;
        case .month:
          result = {
            'startDate': DateTime(today.year, today.month, 1),
            'endDate': today,
            'preset': DateFilterPreset.month,
          };
          break;
        case .year:
          result = {
            'startDate': DateTime(today.year, 1, 1),
            'endDate': today,
            'preset': DateFilterPreset.year,
          };
          break;
        case .lastMonth:
          result = {
            'startDate': DateTime(today.year, today.month - 1, 1),
            'endDate': DateTime(today.year, today.month, 1).subtract(const Duration(days: 1)),
            'preset': DateFilterPreset.lastMonth,
          };
          break;
        case .lastYear:
          result = {
            'startDate': DateTime(today.year - 1, 1, 1),
            'endDate': DateTime(today.year, 1, 1).subtract(const Duration(days: 1)),
            'preset': DateFilterPreset.lastYear,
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
            borderRadius: .circular(2),
            color: context.colorScheme.outline.withAlpha(128),
          ),
        ).toCenter().paddingSymmetric(vertical: 12),
        RadioGroup<DateFilterPreset>(
          groupValue: preset.value,
          onChanged: (v) {
            if (v != null) {
              if (v == .custom) {
                preset.value = v;
              } else {
                handlePreset(v);
              }
            }
          },
          child: Column(
            mainAxisSize: .min,
            children: [
              RadioListTile<DateFilterPreset>(title: Text(DateFilterPreset.all.label), value: .all),
              RadioListTile<DateFilterPreset>(
                title: Text(DateFilterPreset.month.label),
                value: .month,
              ),
              RadioListTile<DateFilterPreset>(
                title: Text(DateFilterPreset.year.label),
                value: .year,
              ),
              RadioListTile<DateFilterPreset>(
                title: Text(DateFilterPreset.lastMonth.label),
                value: .lastMonth,
              ),
              RadioListTile<DateFilterPreset>(
                title: Text(DateFilterPreset.lastYear.label),
                value: .lastYear,
              ),
              RadioListTile<DateFilterPreset>(
                title: Text(DateFilterPreset.custom.label),
                value: .custom,
              ),
              if (preset.value == .custom)
                ClearableTextFormField(
                  controller: dateRangeController,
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
                    if (pickedRange != null && context.mounted) {
                      Navigator.of(context).pop({
                        'startDate': pickedRange.start,
                        'endDate': pickedRange.end,
                        'preset': DateFilterPreset.custom,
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
