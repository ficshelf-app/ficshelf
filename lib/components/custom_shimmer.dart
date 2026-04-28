import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fade_shimmer/fade_shimmer.dart';
import 'package:flutter/material.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

class CustomShimmer extends StatelessWidget {
  const CustomShimmer({super.key, required this.height, required this.width, this.radius});

  final double height;
  final double width;
  final double? radius;

  // Flag to disable shimmer in tests
  static bool disableShimmer = false;

  @override
  Widget build(BuildContext context) {
    // In tests, use a simple Container to avoid timer issues
    if (disableShimmer) {
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: context.colorScheme.surfaceContainerHighest,
          borderRadius: .circular(radius ?? 8),
        ),
      );
    }

    return FadeShimmer(
      height: height,
      width: width,
      baseColor: context.primaryFixedDim,
      highlightColor: context.primaryContainer,
      radius: radius ?? 8,
    );
  }
}

@widgetbook.UseCase(name: 'Default', type: CustomShimmer)
Widget buildCustomShimmerUseCase(BuildContext context) {
  return const CustomShimmer(width: 200, height: 100);
}

