import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/edit/use_fic_form_controller.dart';
import 'package:flutter/services.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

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
          M3ETextFormField(
            controller: form.titleController,
            label: 'Title',
            supportingText: 'e.g., The Adventures of Sherlock Holmes',
            isRequired: true,
            showClearButton: true,
            validator: (value) => value!.isEmpty ? 'Please enter a title' : null,
          ),
          M3ETextFormField(
            controller: form.authorController,
            label: 'Author',
            supportingText: 'e.g., Arthur Conan Doyle',
            isRequired: true,
            showClearButton: true,
            validator: (value) => value!.isEmpty ? 'Please enter an author' : null,
          ),
          M3ETextFormField(
            controller: form.descriptionController,
            label: 'Description',
            supportingText: 'A brief summary of the fanfiction',
            maxLines: 5,
            showClearButton: true,
          ),
          Row(
            spacing: 6,
            children: [
              M3ETextFormField(
                controller: form.wordsController,
                focusNode: form.wordsFocusNode,
                label: 'Words',
                isRequired: true,
                supportingText: 'Number of words in the fic',
                keyboardType: .number,
                showClearButton: true,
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
              M3ETextFormField(
                controller: form.chaptersController,
                label: 'Chapters',
                supportingText: 'Number of chapters',
                keyboardType: .number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                showClearButton: true,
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
