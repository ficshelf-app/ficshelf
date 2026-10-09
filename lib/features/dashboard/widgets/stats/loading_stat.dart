import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LoadingStat extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool hasSubtitle;
  final bool isTop;
  final bool isBottom;
  final bool isLeft;
  final bool isRight;

  const LoadingStat({
    super.key,
    required this.title,
    required this.icon,
    this.hasSubtitle = true,
    this.isTop = true,
    this.isBottom = true,
    this.isLeft = true,
    this.isRight = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    final content = Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Text(title, style: typeScale.titleSmall.copyWith(color: scheme.onSurfaceVariant)),
            Icon(icon, size: 20, color: scheme.onSurfaceVariant.alphaPercent(59)),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        const CustomShimmer(height: 32, width: 80),
        if (hasSubtitle) ...[
          const SizedBox(height: AppSpacing.xs),
          const CustomShimmer(height: 12, width: 120),
        ],
      ],
    ).paddingAll(AppSpacing.lg);

    return M3ECard(
      variant: .filled,
      elevation: 0,
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.only(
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
      child: content,
    );
  }
}
