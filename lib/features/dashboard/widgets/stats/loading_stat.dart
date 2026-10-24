import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/dashboard/widgets/stats/stat_tile.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LoadingStat extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool hasSubtitle;
  final StatTone tone;
  final bool lead;
  final bool isTop;
  final bool isBottom;
  final bool isLeft;
  final bool isRight;

  const LoadingStat({
    super.key,
    required this.title,
    required this.icon,
    this.hasSubtitle = true,
    this.tone = StatTone.secondary,
    this.lead = false,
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
    final colors = tone.colorsOf(scheme);

    final content = Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Text(title, style: typeScale.titleSmall.copyWith(color: colors.onContainer)),
            if (!lead) Icon(icon, size: 20, color: colors.onContainer.alphaPercent(70)),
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

    return StatTile(
      tone: tone,
      sealIcon: lead ? icon : null,
      isTop: isTop,
      isBottom: isBottom,
      isLeft: isLeft,
      isRight: isRight,
      child: content,
    );
  }
}
