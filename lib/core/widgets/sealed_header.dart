import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_ui/material_ui.dart';

class SealedHeader extends StatelessWidget {
  final Color color;
  final Widget seal;
  final double sealTop;
  final double sealRight;
  final Widget child;

  const SealedHeader({
    super.key,
    required this.color,
    required this.seal,
    this.sealTop = -24,
    this.sealRight = -24,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: .circular(AppRadius.xl + 8),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            color: color,
            padding: const .all(AppSpacing.xl),
            child: child,
          ),
          Positioned(top: sealTop, right: sealRight, child: seal),
        ],
      ),
    );
  }
}
