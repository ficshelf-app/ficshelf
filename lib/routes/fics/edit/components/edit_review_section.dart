import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/components/fields/clearable_text_form_field.dart';
import 'package:ficshelf/components/fields/star_rating_form_field.dart';
import 'package:flutter/material.dart';

class EditReviewSection extends StatelessWidget {
  final ValueNotifier<int> rating;
  final TextEditingController reviewController;

  const EditReviewSection({super.key, required this.rating, required this.reviewController});

  @override
  Widget build(BuildContext context) {
    return AppSection(
      header: const AppSectionHeader(title: "Review", subtitle: "Your personal thoughts"),
      child: Column(
        spacing: 12,
        children: [
          StarRatingFormField(
            value: rating.value,
            onChanged: (v) => rating.value = v,
            size: 40,
          ).toCenter(),
          ClearableTextFormField(
            controller: reviewController,
            labelText: 'Review',
            helperText: 'Your thoughts on this fic',
            maxLines: 5,
          ),
        ],
      ).paddingSymmetric(horizontal: 12),
    );
  }
}
