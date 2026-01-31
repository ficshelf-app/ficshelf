import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/fields/clearable_text_form_field.dart';
import 'package:ficshelf/components/modern_filter_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

enum DateFilterPreset {
  all('all', 'All Time'),
  month('month', 'This Month'),
  year('year', 'This Year'),
  lastMonth('lastMonth', 'Last Month'),
  lastYear('lastYear', 'Last Year'),
  custom('custom', 'Custom Range');

  final String value;
  final String label;
  const DateFilterPreset(this.value, this.label);

  static DateFilterPreset fromValue(String? value) {
    return DateFilterPreset.values.firstWhere(
      (e) => e.value == value,
      orElse: () => DateFilterPreset.all,
    );
  }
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
    final preset = useState<DateFilterPreset>(initialPreset ?? .all);

    final dateRangeController = useTextEditingController();

    useEffect(() {
      if (startDate.value != null && endDate.value != null) {
        dateRangeController.text =
            '${DateFormat("MM/dd/yyyy").format(startDate.value!)} - ${DateFormat("MM/dd/yyyy").format(endDate.value!)}';
      } else {
        dateRangeController.text = '';
      }
      return null;
    }, [startDate.value, endDate.value]);

    void handlePreset(DateFilterPreset p) {
      if (p == .custom) {
        preset.value = p;
        return;
      }

      final Map<String, dynamic> result;
      DateTime today = .now();

      switch (p) {
        case .all:
          result = {'startDate': null, 'endDate': null, 'preset': DateFilterPreset.all};
          break;
        case .month:
          result = {
            'startDate': DateTime(today.year, today.month, 1),
            'endDate': DateTime(today.year, today.month + 1, 1).subtract(1.ms),
            'preset': DateFilterPreset.month,
          };
          break;
        case .year:
          result = {
            'startDate': DateTime(today.year, 1, 1),
            'endDate': DateTime(today.year + 1, 1, 1).subtract(1.ms),
            'preset': DateFilterPreset.year,
          };
          break;
        case .lastMonth:
          result = {
            'startDate': DateTime(today.year, today.month - 1, 1),
            'endDate': DateTime(today.year, today.month, 1).subtract(1.ms),
            'preset': DateFilterPreset.lastMonth,
          };
          break;
        case .lastYear:
          result = {
            'startDate': DateTime(today.year - 1, 1, 1),
            'endDate': DateTime(today.year, 1, 1).subtract(1.ms),
            'preset': DateFilterPreset.lastYear,
          };
          break;
        default:
          return;
      }
      Navigator.of(context).pop(result);
    }

    return ModernFilterSheet(
      title: 'Filter by Date',
      child: RadioGroup<DateFilterPreset>(
        groupValue: preset.value,
        onChanged: (v) {
          if (v != null) handlePreset(v);
        },
        child: Column(
          mainAxisSize: .min,
          children: [
            for (final p in DateFilterPreset.values) ...[
              RadioListTile<DateFilterPreset>(
                title: Text(p.label),
                value: p,
                contentPadding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(borderRadius: .circular(12)),
              ),
              if (p == .custom && preset.value == .custom)
                Padding(
                  padding: const .only(top: 8, bottom: 16),
                  child: ClearableTextFormField(
                    controller: dateRangeController,
                    labelText: 'Date Range',
                    readOnly: true,
                    onTap: () async {
                      final pickedRange = await showDateRangePicker(
                        context: context,
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                        initialDateRange: startDate.value != null && endDate.value != null
                            ? DateTimeRange(start: startDate.value!, end: endDate.value!)
                            : null,
                        builder: (context, child) {
                          return Theme(
                            data: Theme.of(context).copyWith(colorScheme: context.colorScheme),
                            child: child!,
                          );
                        },
                      );
                      if (pickedRange != null && context.mounted) {
                        Navigator.of(context).pop({
                          'startDate': pickedRange.start,
                          'endDate': pickedRange.end,
                          'preset': DateFilterPreset.custom,
                        });
                      }
                    },
                  ),
                ),
            ],
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
