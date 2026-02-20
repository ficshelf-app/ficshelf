import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/components/fields/clearable_text_form_field.dart';
import 'package:ficshelf/components/fields/single_select_button.dart';
import 'package:ficshelf/models/fic_status.dart';
import 'package:ficshelf/routes/fics/edit/components/tag_list_form_field.dart';
import 'package:flutter/material.dart';

class EditMetadataSection extends StatelessWidget {
  final TextEditingController sourceController;
  final ValueNotifier<FicStatus> status;
  final TextEditingController createdController;
  final ValueNotifier<DateTime?> createdDate;
  final TextEditingController updatedController;
  final ValueNotifier<DateTime?> updatedDate;
  final ValueNotifier<List<String>> tags;

  const EditMetadataSection({
    super.key,
    required this.sourceController,
    required this.status,
    required this.createdController,
    required this.createdDate,
    required this.updatedController,
    required this.updatedDate,
    required this.tags,
  });

  @override
  Widget build(BuildContext context) {
    return AppSection(
      header: const AppSectionHeader(
        title: "Content & Source",
        subtitle: "URL, stats, and metadata",
      ),
      child: Column(
        spacing: 12,
        children: [
          ClearableTextFormField(
            controller: sourceController,
            labelText: 'Source URL',
            helperText: 'e.g., https://archiveofourown.org/works/...',
            validator: (value) {
              if (value == null || value.isEmpty) return null;
              if (!value.startsWith('http://') && !value.startsWith('https://')) {
                return 'URL must start with http:// or https://';
              }
              final uri = Uri.tryParse(value);
              if (uri == null || !uri.hasAbsolutePath) {
                return 'Please enter a valid URL';
              }
              return null;
            },
          ),
          SingleSelectButton(
            label: 'Fic Status',
            showLabel: false,
            selected: status.value.value,
            options: {
              FicStatus.ongoing.value: FicStatus.ongoing.label,
              FicStatus.complete.value: FicStatus.complete.label,
            },
            onChanged: (value) => status.value = .fromValue(value!),
          ).paddingOnly(bottom: 12),
          Row(
            spacing: 12,
            children: [
              ClearableTextFormField(
                controller: createdController,
                labelText: 'Created',
                readOnly: true,
                onClear: () => createdDate.value = null,
                onTap: () async {
                  DateTime? pickedDate = await showDatePicker(
                    context: context,
                    initialDate: createdDate.value ?? DateTime.now().toUtc(),
                    firstDate: DateTime(1970),
                    lastDate: DateTime.now().toUtc(),
                  );
                  if (pickedDate != null) {
                    pickedDate = pickedDate.toUtc();
                    createdDate.value = pickedDate;
                    createdController.text = pickedDate.toIso8601String().substring(0, 10);
                  }
                },
              ).expanded(),
              ClearableTextFormField(
                controller: updatedController,
                labelText: 'Updated',
                readOnly: true,
                onClear: () => updatedDate.value = null,
                onTap: () async {
                  DateTime? pickedDate = await showDatePicker(
                    context: context,
                    initialDate: updatedDate.value ?? DateTime.now().toUtc(),
                    firstDate: DateTime(1970),
                    lastDate: DateTime.now().toUtc(),
                  );
                  if (pickedDate != null) {
                    pickedDate = pickedDate.toUtc();
                    updatedDate.value = pickedDate;
                    updatedController.text = pickedDate.toIso8601String().substring(0, 10);
                  }
                },
              ).expanded(),
            ],
          ),
          TagListFormField(
            initialTags: tags.value,
            onChanged: (value) => tags.value = value,
            helperText: 'e.g., Angst, F/M, Ship, etc.',
            labelText: 'Tags',
          ),
        ],
      ).paddingSymmetric(horizontal: 12),
    );
  }
}
