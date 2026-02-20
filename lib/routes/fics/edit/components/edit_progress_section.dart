import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/components/fields/date_form_field.dart';
import 'package:ficshelf/components/fields/read_chapter_form_field.dart';
import 'package:ficshelf/components/fields/single_select_button.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:flutter/material.dart';

class EditProgressSection extends StatelessWidget {
  final ValueNotifier<ReadStatus> selectedReadState;
  final ValueNotifier<int> readChapter;
  final ValueNotifier<DateTime?> finishedDate;
  final int maxChapters;

  const EditProgressSection({
    super.key,
    required this.selectedReadState,
    required this.readChapter,
    required this.finishedDate,
    required this.maxChapters,
  });

  @override
  Widget build(BuildContext context) {
    return AppSection(
      header: const AppSectionHeader(title: "Reading Progress", subtitle: "Track your position"),
      child: Column(
        spacing: 12,
        children: [
          SingleSelectButton(
            label: 'Reading Status',
            showLabel: false,
            selected: selectedReadState.value.value,
            options: {
              ReadStatus.unread.value: ReadStatus.unread.label,
              ReadStatus.reading.value: ReadStatus.reading.label,
              ReadStatus.finished.value: ReadStatus.finished.label,
            },
            hiddenOptions: {ReadStatus.abandoned.value: ReadStatus.abandoned.label},
            onChanged: (value) => selectedReadState.value = .fromValue(value!),
          ),
          if (selectedReadState.value == .reading || selectedReadState.value == .abandoned)
            ReadChapterFormField(
              value: readChapter.value,
              maxValue: maxChapters,
              onChanged: (value) => readChapter.value = value,
            ),
          if (selectedReadState.value == .finished)
            DateFormField(
              initialDate: finishedDate.value,
              onDateSelected: (updated) => finishedDate.value = updated,
            ),
        ],
      ).paddingSymmetric(horizontal: 12),
    );
  }
}
