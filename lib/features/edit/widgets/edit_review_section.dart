import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/features/edit/widgets/edit_section.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/fields/star_rating_form_field.dart';
import 'package:ficshelf/features/edit/use_fic_form_controller.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class EditReviewSection extends StatelessWidget {
  final FicFormController form;

  const EditReviewSection({super.key, required this.form});

  @override
  Widget build(BuildContext context) {
    return EditSection(
      title: "Review",
      child: Column(
        spacing: AppSpacing.sm,
        children: [
          Text(
            'Your rating',
            style: M3ETheme.of(context).typeScale.labelLarge
                .copyWith(color: M3ETheme.of(context).colorScheme.onSurfaceVariant),
          ).toCenter(),
          StarRatingFormField(
            value: form.rating.value,
            onChanged: (v) => form.rating.value = v,
            size: 40,
          ).toCenter(),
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
