import 'package:ficshelf/components/fields/star_rating_form_field.dart';
import 'package:ficshelf/components/custom/custom_filter_sheet.dart';
import 'package:flutter/material.dart';

class RatingFilterSheet extends StatelessWidget {
  final int initialRating;

  const RatingFilterSheet({super.key, required this.initialRating});

  @override
  Widget build(BuildContext context) {
    return CustomFilterSheet(
      title: 'Filter by Rating',
      actions: [
        if (initialRating > 0)
          TextButton(onPressed: () => Navigator.pop(context, 0), child: const Text('Clear')),
      ],
      child: Column(
        mainAxisSize: .min,
        children: [
          const SizedBox(height: 16),
          StarRatingFormField(
            value: initialRating,
            size: 44,
            onChanged: (v) {
              Navigator.pop(context, v);
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
