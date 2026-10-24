import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/features/edit/widgets/edit_section.dart';
import 'package:ficshelf/features/edit/use_fic_form_controller.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:flutter/services.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class EditDetailsSection extends StatelessWidget {
  final FicFormController form;

  const EditDetailsSection({super.key, required this.form});

  @override
  Widget build(BuildContext context) {
    return EditSection(
      title: "Details",
      child: Column(
        spacing: AppSpacing.sm,
        children: [
          M3ETextFormField(
            controller: form.titleController,
            label: 'Title',
            isRequired: true,
            showClearButton: true,
            validator: (_) =>
                form.titleController.text.trim().isEmpty ? 'Please enter a title' : null,
          ),
          M3ETextFormField(
            controller: form.authorController,
            label: 'Author',
            isRequired: true,
            showClearButton: true,
            validator: (_) =>
                form.authorController.text.trim().isEmpty ? 'Please enter an author' : null,
          ),
          M3ETextFormField(
            controller: form.descriptionController,
            label: 'Description',
            maxLines: 5,
            showClearButton: true,
          ),
          Row(
            spacing: AppSpacing.sm,
            children: [
              M3ETextFormField(
                controller: form.wordsController,
                focusNode: form.wordsFocusNode,
                label: 'Words',
                isRequired: true,
                keyboardType: .number,
                validator: (_) {
                  final value = form.wordsController.text;
                  if (value.isEmpty) {
                    return 'Required';
                  }
                  final plainValue = value.replaceAll(',', '');
                  if (int.tryParse(plainValue) == null) {
                    return 'Invalid number';
                  }
                  return null;
                },
              ).expanded(flex: 6),
              M3ETextFormField(
                controller: form.chaptersController,
                label: 'Chapters',
                keyboardType: .number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (_) {
                  final value = form.chaptersController.text;
                  if (value.isNotEmpty) {
                    if (int.tryParse(value) == null) {
                      return 'Invalid number';
                    }
                  }
                  return null;
                },
              ).expanded(flex: 4),
            ],
          ),
        ],
      ),
    );
  }
}
