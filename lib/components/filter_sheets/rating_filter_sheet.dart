import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/forms/star_rating_input.dart';
import 'package:flutter/material.dart';

class RatingFilterSheet extends StatelessWidget {
  final int initialRating;

  const RatingFilterSheet({
    super.key,
    required this.initialRating,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 48,
          height: 4,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            color: context.colorScheme.outline.withAlpha(128),
          ),
        ).toCenter().paddingSymmetric(vertical: 12),
        Text(
          "Minimum Rating",
          style: context.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ).paddingOnly(bottom: 16),
        StarRatingInput(
          value: initialRating,
          size: 40,
          onChanged: (v) {
            Navigator.pop(context, v);
          },
        ),
        const SizedBox(height: 16),
        if (initialRating > 0)
          TextButton(
            onPressed: () {
              Navigator.pop(context, 0);
            },
            child: const Text("Clear Filter"),
          ),
        const SizedBox(height: 32),
      ],
    );
  }
}
