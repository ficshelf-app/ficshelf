import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/fields/clearable_text_form_field.dart';
import 'package:ficshelf/core/widgets/filter_section.dart';
import 'package:ficshelf/core/utils/date_preset.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

enum DatePresetSelectorStyle { chips, radios }

class DatePresetSelection {
  final String preset;
  final DateTime? startDate;
  final DateTime? endDate;

  const DatePresetSelection({required this.preset, this.startDate, this.endDate});
}

class DatePresetSelector extends HookWidget {
  final String selectedPreset;
  final DateTime? startDate;
  final DateTime? endDate;
  final ValueChanged<DatePresetSelection> onChanged;
  final DatePresetSelectorStyle style;
  final bool openRangeOnCustomSelect;
  final String dateFormatPattern;

  const DatePresetSelector({
    super.key,
    required this.selectedPreset,
    required this.startDate,
    required this.endDate,
    required this.onChanged,
    required this.style,
    this.openRangeOnCustomSelect = false,
    this.dateFormatPattern = 'MM/dd/yyyy',
  });

  static const presets = ['all', 'month', 'year', 'last_month', 'last_year', 'custom'];

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController();

    useEffect(() {
      if (startDate != null && endDate != null) {
        controller.text =
            '${DateFormat(dateFormatPattern).format(startDate!)} - ${DateFormat(dateFormatPattern).format(endDate!)}';
      } else {
        controller.clear();
      }
      return null;
    }, [startDate, endDate, dateFormatPattern]);

    Future<void> pickRange() async {
      // Keep the month span small: the range calendar lays out every month
      // between firstDate and the anchored month on the first frame, so a
      // wide span locks up web.
      final now = DateTime.now();
      final pickedRange = await M3EDatePicker.showRange(
        context,
        firstDate: DateTime(now.year - 3, now.month, 1),
        lastDate: DateTime(now.year + 1, now.month, 1),
        initialStartDate: startDate,
        initialEndDate: endDate,
      );

      if (pickedRange != null && pickedRange.end != null) {
        onChanged(
          DatePresetSelection(
            preset: 'custom',
            startDate: pickedRange.start,
            endDate: pickedRange.end,
          ),
        );
      }
    }

    Future<void> selectPreset(String preset) async {
      if (preset != 'custom') {
        onChanged(DatePresetSelection(preset: preset));
        return;
      }

      onChanged(DatePresetSelection(preset: preset, startDate: startDate, endDate: endDate));
      if (openRangeOnCustomSelect) {
        await pickRange();
      }
    }

    final customRangeField = selectedPreset == 'custom'
        ? ClearableTextFormField(
            controller: controller,
            labelText: 'Date Range',
            readOnly: true,
            onTap: pickRange,
          )
        : null;

    return switch (style) {
      .chips => Column(
        crossAxisAlignment: .stretch,
        children: [
          SelectionChipGroup<String>(
            selected: selectedPreset,
            options: presets.map(
              (preset) => SelectionChipOption(value: preset, label: labelForPreset(preset)),
            ),
            onChanged: selectPreset,
          ),
          if (customRangeField != null)
            customRangeField.paddingOnly(top: 8).animate().fadeIn().slideY(begin: -0.2),
        ],
      ),
      .radios => RadioGroup<String>(
        groupValue: selectedPreset,
        onChanged: (preset) {
          if (preset != null) {
            selectPreset(preset);
          }
        },
        child: Column(
          mainAxisSize: .min,
          children: [
            for (final preset in presets) ...[
              Material(
                color: Colors.transparent,
                child: RadioListTile<String>(
                  title: Text(labelForPreset(preset)),
                  value: preset,
                  contentPadding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                ),
              ),
              if (preset == 'custom' && customRangeField != null)
                customRangeField.paddingOnly(top: 8, bottom: 16),
            ],
          ],
        ),
      ),
    };
  }
}
