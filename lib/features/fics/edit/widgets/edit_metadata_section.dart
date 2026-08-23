import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:date_picker_plus/date_picker_plus.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/fields/clearable_text_form_field.dart';
import 'package:ficshelf/core/widgets/fields/single_select_button.dart';
import 'package:ficshelf/core/network/dto/fic_status.dart';
import 'package:ficshelf/features/fics/edit/widgets/tag_list_form_field.dart';
import 'package:ficshelf/features/fics/edit/use_fic_form_controller.dart';
import 'package:flutter/material.dart';

class EditMetadataSection extends StatelessWidget {
  final FicFormController form;

  const EditMetadataSection({super.key, required this.form});

  @override
  Widget build(BuildContext context) {
    return AppSection(
      header: const AppSectionHeader(
        title: "Content Metadata",
        subtitle: "Status, dates, and tags",
      ),
      child: Column(
        spacing: 12,
        children: [
          SingleSelectButton(
            label: 'Fic Status',
            showLabel: false,
            selected: form.status.value.value,
            options: {
              FicStatus.ongoing.value: FicStatus.ongoing.label,
              FicStatus.complete.value: FicStatus.complete.label,
            },
            onChanged: (value) => form.status.value = .fromValue(value!),
          ).paddingOnly(bottom: 12),
          Row(
            spacing: 12,
            children: [
              ClearableTextFormField(
                controller: form.createdController,
                labelText: 'Created',
                readOnly: true,
                onClear: () => form.createdDate.value = null,
                onTap: () async {
                  DateTime? pickedDate = await showDatePickerDialog(
                    context: context,
                    selectedDate: form.createdDate.value ?? DateTime.now().toUtc(),
                    minDate: DateTime(1970),
                    maxDate: DateTime.now().toUtc(),
                    width: .infinity,
                    padding: const .symmetric(horizontal: 16),
                  );
                  if (pickedDate != null) {
                    pickedDate = pickedDate.toUtc();
                    form.createdDate.value = pickedDate;
                    form.createdController.text = pickedDate.toIso8601String().substring(0, 10);
                  }
                },
              ).expanded(),
              ClearableTextFormField(
                controller: form.updatedController,
                labelText: 'Updated',
                readOnly: true,
                onClear: () => form.updatedDate.value = null,
                onTap: () async {
                  DateTime? pickedDate = await showDatePickerDialog(
                    context: context,
                    selectedDate: form.updatedDate.value ?? DateTime.now().toUtc(),
                    minDate: DateTime(1970),
                    maxDate: DateTime.now().toUtc(),
                    width: .infinity,
                    padding: const .symmetric(horizontal: 16),
                  );
                  if (pickedDate != null) {
                    pickedDate = pickedDate.toUtc();
                    form.updatedDate.value = pickedDate;
                    form.updatedController.text = pickedDate.toIso8601String().substring(0, 10);
                  }
                },
              ).expanded(),
            ],
          ),
          TagListFormField(
            initialTags: form.tags.value,
            onChanged: (value) => form.tags.value = value,
            helperText: 'e.g., Angst, F/M, Ship, etc.',
            labelText: 'Tags',
          ),
        ],
      ).paddingSymmetric(horizontal: 12),
    );
  }
}
