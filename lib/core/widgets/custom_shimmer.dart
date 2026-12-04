import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class CustomShimmer extends StatelessWidget {
  const new({required this.height, required this.width, super.key, this.radius});

  final double height;
  final double width;
  final double? radius;

  static bool disableShimmer = false;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius ?? AppRadius.sm);
    Widget box(Color? color) => Container(
      height: height,
      width: width,
      decoration: BoxDecoration(color: color, borderRadius: borderRadius),
    );

    if (disableShimmer) return box(M3ETheme.of(context).colorScheme.surfaceContainerHighest);

    final baseColor = context.primaryFixedDim;
    final highlightColor = context.primaryContainer;
    return Animate(onPlay: (controller) => controller.repeat(reverse: true)).custom(
      duration: const Duration(seconds: 1),
      curve: Curves.easeInOut,
      builder: (_, value, _) => box(Color.lerp(baseColor, highlightColor, value)),
    );
  }
}
