import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:ficshelf/features/shelves/widgets/shelf_meta_stat.dart';
import 'package:ficshelf/features/shelves/widgets/shelf_preview.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';

class ShelfBrowseCard extends StatelessWidget {
  final ShelfBrowseData shelfData;
  final VoidCallback onEdit;

  const ShelfBrowseCard({super.key, required this.shelfData, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final shelf = shelfData.stats.shelf;
    final hasDescription = shelf.description != null && shelf.description!.isNotEmpty;
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;
    final shelfColor = ShelfColors.parseColor(shelf.color) ?? scheme.primary;
    final stats = shelfData.stats;
    final numberFormat = NumberFormat.compact();

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Row(
          crossAxisAlignment: hasDescription ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: shelfColor.alphaPercent(12), shape: .circle),
              child: Icon(ShelfIcons.getIcon(shelf.icon), color: shelfColor, size: 22),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              crossAxisAlignment: .start,
              mainAxisAlignment: hasDescription
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                Text(
                  shelf.name,
                  style: typeScale.titleMedium.copyWith(fontWeight: .w800, color: scheme.onSurface),
                ),
                if (hasDescription)
                  Text(
                    shelf.description!,
                    style: typeScale.bodySmall.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: .ellipsis,
                  ).paddingOnly(top: AppSpacing.xs),
              ],
            ).expanded(),
            M3EIconButton(
              icon: const Icon(M3EIcons.edit, size: 18),
              tooltip: 'Edit shelf',
              onPressed: onEdit,
              variant: .standard,
            ),
          ],
        ),
        ShelfPreview(shelfColor: shelfColor, previewFics: shelfData.previewFics),
        M3EDivider(color: scheme.outline.alphaPercent(8)),
        Wrap(
          spacing: AppSpacing.lg,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: .center,
          children: [
            ShelfMetaStat(
              label: 'Fics',
              value: numberFormat.format(stats.ficCount),
              icon: Icons.auto_stories_rounded,
            ),
            ShelfMetaStat(
              label: 'Words',
              value: numberFormat.format(stats.totalWords),
              icon: Icons.notes_rounded,
            ),
            if (stats.readingCount > 0)
              ShelfMetaStat(
                label: 'Reading',
                value: numberFormat.format(stats.readingCount),
                icon: Icons.bookmark_rounded,
              ),
          ],
        ).paddingSymmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm + AppSpacing.xxs),
      ],
    ).paddingAll(AppSpacing.md);
  }
}
