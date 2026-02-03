import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/fields/clearable_text_form_field.dart';
import 'package:ficshelf/components/custom/custom_filter_sheet.dart';
import 'package:ficshelf/utils/date_preset.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

class DateFilterSheet extends HookWidget {
  final DateTime? initialStartDate;
  final DateTime? initialEndDate;
  final String initialPreset;

  const DateFilterSheet({
    super.key,
    this.initialStartDate,
    this.initialEndDate,
    required this.initialPreset,
  });

  @override
  Widget build(BuildContext context) {
    final startDate = useState<DateTime?>(initialStartDate);
    final endDate = useState<DateTime?>(initialEndDate);
    final preset = useState<String>(initialPreset);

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

    void handlePreset(String p) {
      if (p == 'custom') {
        preset.value = p;
        return;
      }

      final Map<String, dynamic> result;

      switch (p) {
        case 'all':
          result = {'preset': 'all'};
          break;
        case 'month':
          result = {'preset': 'month'};
          break;
        case 'year':
          result = {'preset': 'year'};
          break;
        case 'last_month':
          result = {'preset': 'last_month'};
          break;
        case 'last_year':
          result = {'preset': 'last_year'};
          break;
        default:
          return;
      }
      Navigator.of(context).pop(result);
    }

    return CustomFilterSheet(
      title: 'Filter by Date',
      child: RadioGroup<String>(
        groupValue: preset.value,
        onChanged: (v) {
          if (v != null) handlePreset(v);
        },
        child: Column(
          mainAxisSize: .min,
          children: [
            for (final p in ['all', 'month', 'year', 'last_month', 'last_year', 'custom']) ...[
              RadioListTile<String>(
                title: Text(labelForPreset(p)),
                value: p,
                contentPadding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(borderRadius: .circular(12)),
              ),
              if (p == 'custom' && preset.value == 'custom')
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
                          'preset': 'custom',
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
