import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/fields/date_form_field.dart';
import 'package:ficshelf/core/widgets/domain/read_chapter_form_field.dart';
import 'package:ficshelf/core/widgets/fields/single_select_button.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:ficshelf/features/edit/use_fic_form_controller.dart';
import 'package:material_ui/material_ui.dart';

class EditProgressSection extends StatelessWidget {
  final FicFormController form;

  const EditProgressSection({super.key, required this.form});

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
            selected: form.readStatus.value.value,
            options: {
              ReadStatus.unread.value: ReadStatus.unread.label,
              ReadStatus.reading.value: ReadStatus.reading.label,
              ReadStatus.finished.value: ReadStatus.finished.label,
            },
            hiddenOptions: {ReadStatus.abandoned.value: ReadStatus.abandoned.label},
            onChanged: (value) => form.readStatus.value = .fromValue(value!),
          ),
          if (form.readStatus.value == .reading || form.readStatus.value == .abandoned)
            ReadChapterFormField(
              value: form.readChapter.value,
              maxValue: form.maxChapters,
              onChanged: (value) => form.readChapter.value = value,
            ),
          if (form.readStatus.value == .finished)
            DateFormField(
              initialDate: form.finishedDate.value,
              onDateSelected: (updated) => form.finishedDate.value = updated,
            ),
        ],
      ).paddingSymmetric(horizontal: 12),
    );
  }
}
