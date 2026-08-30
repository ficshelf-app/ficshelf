import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

class DateFormField extends HookWidget {
  const DateFormField({
    super.key,
    this.label = "Select Date",
    this.initialDate,
    this.onDateSelected,
    this.useCompact = false,
  });

  final String label;
  final bool useCompact;
  final DateTime? initialDate;
  final ValueChanged<DateTime?>? onDateSelected;

  @override
  Widget build(BuildContext context) {
    final selectedDate = useState<DateTime>(initialDate ?? .now());

    final dateController = useTextEditingController(
      text: DateFormat('MM/dd/yyyy').format(selectedDate.value),
    );

    Future<void> selectDate() async {
      final DateTime? picked = await M3EDatePicker.show(
        context,
        initialDate: selectedDate.value,
        firstDate: DateTime(2000),
        lastDate: DateTime(2101),
      );

      if (picked != null && picked != selectedDate.value) {
        selectedDate.value = picked;
        onDateSelected?.call(picked);
        // Guard the write-back: same-text writes reset the selection and can
        // clobber the cursor (the field is readOnly, but stay safe).
        final newText = DateFormat('MM/dd/yyyy').format(picked);
        if (dateController.text != newText) {
          dateController.text = newText;
        }
      }
    }

    return M3ETextFormField(
      controller: dateController,
      label: label,
      leading: const Icon(M3EIcons.calendar_month_rounded),
      readOnly: true,
      onTap: selectDate,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please select a date';
        }
        return null;
      },
    );
  }
}
