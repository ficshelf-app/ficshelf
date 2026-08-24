import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/fields/clearable_text_form_field.dart';
import 'package:ficshelf/features/edit/use_fic_form_controller.dart';
import 'package:material_ui/material_ui.dart';

class EditSourceSection extends StatelessWidget {
  final FicFormController form;

  const EditSourceSection({super.key, required this.form});

  @override
  Widget build(BuildContext context) {
    return AppSection(
      header: const AppSectionHeader(
        title: "Source URL",
        subtitle: "Paste a link to fetch metadata",
      ),
      child: Column(
        spacing: 12,
        children: [
          ClearableTextFormField(
            controller: form.sourceController,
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
        ],
      ).paddingSymmetric(horizontal: 12),
    );
  }
}
