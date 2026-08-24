import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/fields/clearable_text_form_field.dart';
import 'package:ficshelf/features/edit/use_fic_form_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class EditDetailsSection extends StatelessWidget {
  final FicFormController form;

  const EditDetailsSection({super.key, required this.form});

  @override
  Widget build(BuildContext context) {
    return AppSection(
      header: const AppSectionHeader(title: "Details", subtitle: "Basic information about the fic"),
      child: Column(
        spacing: 6,
        children: [
          ClearableTextFormField(
            controller: form.titleController,
            labelText: 'Title',
            helperText: 'e.g., The Adventures of Sherlock Holmes',
            required: true,
            validator: (value) => value!.isEmpty ? 'Please enter a title' : null,
          ),
          ClearableTextFormField(
            controller: form.authorController,
            labelText: 'Author',
            helperText: 'e.g., Arthur Conan Doyle',
            required: true,
            validator: (value) => value!.isEmpty ? 'Please enter an author' : null,
          ),
          ClearableTextFormField(
            controller: form.descriptionController,
            labelText: 'Description',
            helperText: 'A brief summary of the fanfiction',
            maxLines: 5,
          ),
          Row(
            spacing: 6,
            children: [
              ClearableTextFormField(
                controller: form.wordsController,
                focusNode: form.wordsFocusNode,
                labelText: 'Words',
                required: true,
                helperText: 'Number of words in the fic',
                keyboardType: .number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Required';
                  }
                  final plainValue = value.replaceAll(',', '');
                  if (int.tryParse(plainValue) == null) {
                    return 'Invalid number';
                  }
                  return null;
                },
              ).expanded(flex: 6),
              ClearableTextFormField(
                controller: form.chaptersController,
                labelText: 'Chapters',
                helperText: 'Number of chapters',
                keyboardType: .number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (value) {
                  if (value != null && value.isNotEmpty) {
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
      ).paddingSymmetric(horizontal: 12),
    );
  }
}
