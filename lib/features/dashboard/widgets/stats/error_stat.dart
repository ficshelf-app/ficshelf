import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/dashboard/widgets/stats/stat_tile.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ErrorStat extends StatelessWidget {
  const new({
    required this.title,
    super.key,
    this.lead = false,
    this.corners = const StatCorners(),
  });
  final String title;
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
            Icon(M3EIcons.error_outline, size: AppIconSize.md, color: colors.onContainer),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '—',
          style: typeScale.headlineLarge.copyWith(fontWeight: .w700, color: colors.onContainer),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text('Unavailable', style: typeScale.bodySmall.copyWith(color: colors.onContainer)),
      ],
    ).paddingAll(lead.statContentPadding);

    return StatTile(tone: StatTone.secondary, corners: corners, child: content);
  }
}
