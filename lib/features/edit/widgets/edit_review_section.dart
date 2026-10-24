import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/fields/star_rating_form_field.dart';
import 'package:ficshelf/features/edit/use_fic_form_controller.dart';
import 'package:ficshelf/features/edit/widgets/edit_section.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class EditReviewSection extends StatelessWidget {
  const new({required this.form, super.key});
  final FicFormController form;

  @override
  Widget build(BuildContext context) {
    return EditSection(
      title: 'Review',
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: AppSpacing.sm,
        children: [
          StarRatingFormField(value: form.rating.value, onChanged: (v) => form.rating.value = v),
          M3ETextFormField(
            controller: form.reviewController,
            label: 'Write a review',
            maxLines: 5,
            showClearButton: true,
          ),
        ],
      ),
    );
  }
}
