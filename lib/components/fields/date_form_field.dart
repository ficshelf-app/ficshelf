import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:date_picker_plus/date_picker_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:ficshelf/components/custom/custom_input_wrapper.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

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
      text: useCompact
          ? 'Finished on: ${DateFormat("MM/dd/yyyy").format(selectedDate.value)}'
          : DateFormat('MM/dd/yyyy').format(selectedDate.value),
    );

    Future<void> selectDate() async {
      final DateTime? picked = await showDatePickerDialog(
        context: context,
        displayedDate: selectedDate.value,
        minDate: DateTime(2000),
        maxDate: DateTime(2101),
        selectedDate: selectedDate.value,
        padding: const .symmetric(horizontal: 16),
        width: .infinity,
      );

      if (picked != null && picked != selectedDate.value) {
        selectedDate.value = picked;
        onDateSelected?.call(picked);
        dateController.text = useCompact
            ? 'Finished on: ${DateFormat("MM/dd/yyyy").format(selectedDate.value)}'
            : DateFormat('MM/dd/yyyy').format(picked);
      }
    }

    final focusNode = useFocusNode();

    if (useCompact) {
      return CustomInputWrapper(
        focusNode: focusNode,
        child: TextFormField(
          controller: dateController,
          focusNode: focusNode,
          readOnly: true,
          onTap: selectDate,
          style: context.bodyMedium,
          textAlign: .center,
          decoration: InputDecoration(
            isDense: true,
            hintText: 'MM/DD/YYYY',
            prefixIcon: const Icon(Icons.calendar_today, size: 18).paddingStart(12),
            prefixIconColor: context.outline,
            prefixIconConstraints: const BoxConstraints(maxWidth: 0),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please select a date';
            }
            return null;
          },
        ),
      );
    }

    return CustomInputWrapper(
      focusNode: focusNode,
      child: TextFormField(
        controller: dateController,
        focusNode: focusNode,
        readOnly: true,
        onTap: selectDate,
        decoration: InputDecoration(
          labelText: label,
          hintText: 'MM/DD/YYYY',
          prefixIcon: const Icon(Icons.calendar_today),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please select a date';
          }
          return null;
        },
      ),
    );
  }
}

@widgetbook.UseCase(name: 'Default', type: DateFormField)
Widget buildDateFormFieldUseCase(BuildContext context) {
  return const Padding(
    padding: EdgeInsets.all(16.0),
    child: DateFormField(
      label: 'Published Date',
    ),
  );
}

@widgetbook.UseCase(name: 'Compact', type: DateFormField)
Widget buildDateFormFieldCompactUseCase(BuildContext context) {
  return const Padding(
    padding: EdgeInsets.all(16.0),
    child: DateFormField(
      useCompact: true,
    ),
  );
}

