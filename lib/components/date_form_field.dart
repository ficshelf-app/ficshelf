import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart'; // Add 'intl' package to pubspec.yaml for date formatting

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
    final selectedDate = useState<DateTime>(initialDate ?? DateTime.now());

    final dateController = useTextEditingController(
      text: useCompact
          ? 'Finished on: ${DateFormat("MM/dd/yyyy").format(selectedDate.value)}'
          : DateFormat('MM/dd/yyyy').format(selectedDate.value),
    );

    Future<void> selectDate() async {
      final DateTime? picked = await showDatePicker(
        context: context,
        initialDate: selectedDate.value,
        firstDate: DateTime(2000),
        lastDate: DateTime(2101),
      );

      if (picked != null && picked != selectedDate.value) {
        selectedDate.value = picked;
        onDateSelected?.call(picked);
        dateController.text = useCompact
            ? 'Finished on: ${DateFormat("MM/dd/yyyy").format(selectedDate.value)}'
            : DateFormat('MM/dd/yyyy').format(picked);
      }
    }

    if (useCompact) {
      return TextFormField(
        controller: dateController,
        readOnly: true,
        onTap: selectDate,
        style: context.bodyMedium,
        textAlign: TextAlign.center,
        scrollPadding: EdgeInsets.zero,
        decoration: InputDecoration(
          hintText: 'MM/DD/YYYY',
          prefixIcon: const Icon(
            Icons.calendar_today,
            size: 18,
          ).paddingStart(8),
          prefixIconColor: context.secondary,
          prefixIconConstraints: const BoxConstraints(maxWidth: 0),
          contentPadding: EdgeInsets.zero,
          constraints: const BoxConstraints(maxHeight: 32),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(100.0),
          ),
          filled: true,
          fillColor: context.surfaceContainerHigh,
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please select a date';
          }
          return null;
        },
      );
    }

    return TextFormField(
      controller: dateController,
      readOnly: true,
      onTap: selectDate,
      decoration: InputDecoration(
        labelText: label,
        hintText: 'MM/DD/YYYY',
        prefixIcon: const Icon(Icons.calendar_today),
        border: const OutlineInputBorder(),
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
