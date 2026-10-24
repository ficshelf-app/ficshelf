import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/features/edit/widgets/edit_section.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/fields/single_select_button.dart';
import 'package:ficshelf/core/network/dto/fic_status.dart';
import 'package:ficshelf/features/edit/widgets/tag_list_form_field.dart';
import 'package:ficshelf/features/edit/use_fic_form_controller.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class EditMetadataSection extends StatelessWidget {
  final FicFormController form;

  const EditMetadataSection({super.key, required this.form});

  @override
  Widget build(BuildContext context) {
    return EditSection(
      title: "Content metadata",
      child: Column(
        spacing: AppSpacing.sm,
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
          ).paddingOnly(bottom: AppSpacing.md),
          Row(
            spacing: AppSpacing.sm,
            children: [
              _DateField(
                label: 'Created',
                controller: form.createdController,
                date: form.createdDate,
              ).expanded(),
              _DateField(
                label: 'Updated',
                controller: form.updatedController,
                date: form.updatedDate,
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
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final ValueNotifier<DateTime?> date;

  const _DateField({required this.label, required this.controller, required this.date});

  @override
  Widget build(BuildContext context) {
    return M3ETextFormField(
      controller: controller,
      label: label,
      readOnly: true,
      showClearButton: true,
      onChanged: (val) {
        if (val.isEmpty) date.value = null;
      },
      onTap: () async {
        final picked = await M3EDatePicker.show(
          context,
          initialDate: date.value ?? DateTime.now().toUtc(),
          firstDate: DateTime(1970),
          lastDate: DateTime.now().toUtc(),
        );
        if (picked == null) return;
        date.value = picked.toUtc();
        controller.text = picked.toUtc().toIso8601String().substring(0, 10);
      },
    );
  }
}
