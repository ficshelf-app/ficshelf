import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart'; // Add 'intl' package to pubspec.yaml for date formatting

class DateFormField extends HookWidget {
  const DateFormField({
    super.key,
    this.label = "Select Date",
    this.onDateSelected,
  });

  final String? label;
  final ValueChanged<DateTime?>? onDateSelected;

  @override
  Widget build(BuildContext context) {
    final selectedDate = useState<DateTime>(DateTime.now());

    final dateController = useTextEditingController(
      text: DateFormat("MM/dd/yyyy").format(selectedDate.value),
    );

    Future<void> selectDate() async {
      final DateTime? picked = await showDatePicker(
        context: context,
        initialDate: selectedDate.value,
        firstDate: DateTime(2000),
        lastDate: DateTime(2101),
        builder: (context, child) {
          return Theme(
            data: ThemeData(
              useMaterial3: true,
              colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: Theme.of(context).colorScheme.primary,
                onPrimary: Colors.white,
                onSurface: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            child: child!,
          );
        },
      );

      if (picked != null && picked != selectedDate.value) {
        selectedDate.value = picked;
        onDateSelected?.call(picked);
        dateController.text = DateFormat('MM/dd/yyyy').format(picked);
      }
    }

    return TextFormField(
      controller: dateController,
      readOnly: true,
      onTap: selectDate,
      decoration: InputDecoration(
        labelText: label,
        hintText: 'MM/DD/YYYY',
        prefixIcon: Icon(Icons.calendar_today),
        border: OutlineInputBorder(),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please select a date';
        }
        return null;
      },
    );
  }
}
