import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fade_shimmer/fade_shimmer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class CustomShimmer extends HookWidget {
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
