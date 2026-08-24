import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LoadingStat extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isTop;
  final bool isBottom;
  final bool isLeft;
  final bool isRight;

  const LoadingStat({
    super.key,
    required this.title,
    required this.icon,
    this.isTop = true,
    this.isBottom = true,
    this.isLeft = true,
    this.isRight = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      elevation: 0,
      margin: .zero,
      clipBehavior: .hardEdge,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: .only(
          topLeft: isTop && isLeft
              ? const Radius.circular(AppRadius.lg)
              : const Radius.circular(AppRadius.cornerJoin),
          topRight: isTop && isRight
              ? const Radius.circular(AppRadius.lg)
              : const Radius.circular(AppRadius.cornerJoin),
          bottomLeft: isBottom && isLeft
              ? const Radius.circular(AppRadius.lg)
              : const Radius.circular(AppRadius.cornerJoin),
          bottomRight: isBottom && isRight
              ? const Radius.circular(AppRadius.lg)
              : const Radius.circular(AppRadius.cornerJoin),
        ),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Row(
            mainAxisAlignment: .spaceBetween,
            children: [
              Text(
                title,
                style: theme.typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
              ),
              Icon(icon, size: AppSpacing.lg, color: scheme.onSurfaceVariant.alphaPercent(59)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          const CustomShimmer(height: 24, width: 80),
          const SizedBox(height: AppSpacing.xs),
          const CustomShimmer(height: 12, width: 120),
        ],
      ).paddingAll(AppSpacing.lg),
    );
  }
}
