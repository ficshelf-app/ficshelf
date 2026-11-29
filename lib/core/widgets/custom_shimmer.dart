import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fade_shimmer/fade_shimmer.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class CustomShimmer extends StatelessWidget {
  const new({required this.height, required this.width, super.key, this.radius});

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
          color: M3ETheme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: .circular(radius ?? AppRadius.sm),
        ),
      );
    }

    return FadeShimmer(
      height: height,
      width: width,
      baseColor: context.primaryFixedDim,
      highlightColor: context.primaryContainer,
      radius: radius ?? AppRadius.sm,
    );
  }
}
