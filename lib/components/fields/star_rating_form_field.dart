import 'package:flutter/material.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

class StarRatingFormField extends StatelessWidget {
  final int value;
  final ValueChanged<int>? onChanged;
  final double size;
  final Color? color;

  const StarRatingFormField({
    super.key,
    required this.value,
    this.onChanged,
    this.size = 32.0,
    this.color,
  }) : assert(value >= 0 && value <= 10, 'Value must be between 0 and 10');

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? Colors.amber;

    return Row(
      mainAxisSize: .min,
      children: .generate(5, (index) {
        final starValue = (index + 1) * 2;
        IconData icon;
        if (value >= starValue) {
          icon = Icons.star;
        } else if (value >= starValue - 1) {
          icon = Icons.star_half;
        } else {
          icon = Icons.star_border;
        }

        final widget = Icon(icon, size: size, color: value == 0 ? Colors.grey : effectiveColor);

        if (onChanged == null) return widget;

        return GestureDetector(
          onTapUp: (details) {
            final renderBox = context.findRenderObject() as RenderBox?;
            if (renderBox == null) return;

            final tapPosition = details.localPosition.dx;

            final isHalf = tapPosition < (size / 2);
            final newValue = isHalf ? (index * 2) + 1 : (index * 2) + 2;

            if (newValue == value) {
              onChanged!(0);
            } else {
              onChanged!(newValue);
            }
          },
          child: Container(color: Colors.transparent, child: widget),
        );
      }),
    );
  }
}

@widgetbook.UseCase(name: 'Default', type: StarRatingFormField)
Widget buildStarRatingFormFieldUseCase(BuildContext context) {
  return const StarRatingFormField(value: 6);
}

