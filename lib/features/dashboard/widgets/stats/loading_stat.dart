import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/features/dashboard/widgets/stats/stat_tile.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LoadingStat extends StatelessWidget {
  const new({
    required this.title,
    required this.icon,
    super.key,
    this.hasSubtitle = true,
    this.lead = false,
    this.corners = const StatCorners(),
  });
  final String title;
  final IconData icon;
  final bool hasSubtitle;
  final bool lead;
  final StatCorners corners;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;
    final colors = StatTone.secondary.colorsOf(scheme);

    final content = Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Text(title, style: typeScale.titleSmall.copyWith(color: colors.onContainer)),
            Icon(icon, size: AppIconSize.md, color: colors.onContainer.alphaPercent(70)),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        const CustomShimmer(height: 32, width: 80),
        if (hasSubtitle) ...[
          const SizedBox(height: AppSpacing.xs),
          const CustomShimmer(height: 12, width: 120),
        ],
      ],
    ).paddingAll(lead.statContentPadding);

    return StatTile(tone: StatTone.secondary, corners: corners, child: content);
  }
}
