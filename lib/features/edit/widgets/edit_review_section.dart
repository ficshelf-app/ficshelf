import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/fields/star_rating_form_field.dart';
import 'package:ficshelf/features/edit/use_fic_form_controller.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class EditReviewSection extends StatelessWidget {
  final FicFormController form;

  const EditReviewSection({super.key, required this.form});

  @override
  Widget build(BuildContext context) {
    return AppSection(
      header: const AppSectionHeader(title: "Review", subtitle: "Your personal thoughts"),
      child: Column(
        spacing: 12,
        children: [
          StarRatingFormField(
            value: form.rating.value,
            onChanged: (v) => form.rating.value = v,
            size: 40,
          ).toCenter(),
          M3ETextFormField(
            controller: form.reviewController,
            label: 'Review',
            supportingText: 'Your thoughts on this fic',
            maxLines: 5,
            showClearButton: true,
          ),
        ],
      ).paddingSymmetric(horizontal: 12),
    );
  }
}
