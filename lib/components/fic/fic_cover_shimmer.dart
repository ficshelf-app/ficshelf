import 'package:ficshelf/components/display/custom_shimmer.dart';
import 'package:flutter/material.dart';

class FicCoverShimmer extends StatelessWidget {
  final double width;
  final double height;
  final double? radius;

  const FicCoverShimmer({super.key, required this.width, required this.height, this.radius});

  @override
  Widget build(BuildContext context) {
    return CustomShimmer(width: width, height: height, radius: radius ?? 12);
  }
}
