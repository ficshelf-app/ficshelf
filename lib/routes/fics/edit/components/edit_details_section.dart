import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/components/fields/clearable_text_form_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class EditDetailsSection extends StatelessWidget {
  final TextEditingController titleController;
  final TextEditingController authorController;
  final TextEditingController descriptionController;
  final TextEditingController wordsController;
  final TextEditingController chaptersController;
  final FocusNode wordsFocusNode;

  const EditDetailsSection({
    super.key,
    required this.titleController,
    required this.authorController,
    required this.descriptionController,
    required this.wordsController,
    required this.chaptersController,
    required this.wordsFocusNode,
  });

  @override
  Widget build(BuildContext context) {
    return AppSection(
      header: const AppSectionHeader(title: "Details", subtitle: "Basic information about the fic"),
      child: Column(
        spacing: 6,
        children: [
          ClearableTextFormField(
            controller: titleController,
            labelText: 'Title',
            helperText: 'e.g., The Adventures of Sherlock Holmes',
            required: true,
            validator: (value) => value!.isEmpty ? 'Please enter a title' : null,
          ),
          ClearableTextFormField(
            controller: authorController,
            labelText: 'Author',
            helperText: 'e.g., Arthur Conan Doyle',
            required: true,
            validator: (value) => value!.isEmpty ? 'Please enter an author' : null,
          ),
          ClearableTextFormField(
            controller: descriptionController,
            labelText: 'Description',
            helperText: 'A brief summary of the fanfiction',
            maxLines: 5,
          ),
          Row(
            spacing: 6,
            children: [
              ClearableTextFormField(
                controller: wordsController,
                focusNode: wordsFocusNode,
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
                controller: chaptersController,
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
