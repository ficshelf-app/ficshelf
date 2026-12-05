import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/model/fic_status.dart';
import 'package:ficshelf/core/utils/date_formats.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/fields/single_select_button.dart';
import 'package:ficshelf/features/edit/use_fic_form_controller.dart';
import 'package:ficshelf/features/edit/widgets/tag_list_form_field.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class EditMetadataSection extends StatelessWidget {
  const new({required this.form, super.key});
  final FicFormController form;

  @override
  Widget build(BuildContext context) {
    return AppSection.titled(
      title: 'Content metadata',
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: AppSpacing.sm,
        children: [
          Align(
            alignment: .centerLeft,
            child: SingleSelectButton(
              selected: form.status.value.value,
              options: {
                FicStatus.ongoing.value: FicStatus.ongoing.label,
                FicStatus.complete.value: FicStatus.complete.label,
              },
              onChanged: (value) => form.status.value = .fromValue(value),
            ),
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
            inputController: form.tagInputController,
            initialTags: form.tags.value,
            onChanged: (value) => form.tags.value = value,
            labelText: 'Tags',
          ),
          TagListFormField(
            inputController: form.pairingInputController,
            initialTags: form.pairings.value,
            onChanged: (value) => form.pairings.value = value,
            labelText: 'Pairings',
            noun: 'pairing',
          ),
          TagListFormField(
            inputController: form.fandomInputController,
            initialTags: form.fandoms.value,
            onChanged: (value) => form.fandoms.value = value,
            labelText: 'Fandoms',
            noun: 'fandom',
          ),
          TagListFormField(
            inputController: form.characterInputController,
            initialTags: form.characters.value,
            onChanged: (value) => form.characters.value = value,
            labelText: 'Characters',
            noun: 'character',
          ),
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const new({required this.label, required this.controller, required this.date});
  final String label;
  final TextEditingController controller;
  final ValueNotifier<DateTime?> date;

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
          initialDate: date.value?.toLocal() ?? DateTime.now(),
          firstDate: DateTime(1970),
          lastDate: DateTime.now(),
        );
        if (picked == null) return;
        date.value = picked.toUtc();
        controller.text = formatDay(picked);
      },
    );
  }
}
