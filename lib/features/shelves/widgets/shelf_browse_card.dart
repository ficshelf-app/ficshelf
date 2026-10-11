import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:ficshelf/features/shelves/widgets/shelf_meta_stat.dart';
import 'package:ficshelf/features/shelves/widgets/shelf_preview.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ShelfBrowseCard extends StatelessWidget {
  final ShelfBrowseData shelfData;
  final VoidCallback onEdit;
  final VoidCallback? onTap;

  const ShelfBrowseCard({super.key, required this.shelfData, required this.onEdit, this.onTap});

  @override
  Widget build(BuildContext context) {
    final shelf = shelfData.stats.shelf;
    final hasDescription = shelf.description != null && shelf.description!.isNotEmpty;
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;
    final shelfColor = ShelfColors.parseColor(shelf.color) ?? scheme.primary;
    final stats = shelfData.stats;
    final numberFormat = NumberFormat.compact();

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      padding: const EdgeInsets.all(AppSpacing.md),
      onPressed: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: hasDescription
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: shelfColor.alphaPercent(14),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(ShelfIcons.getIcon(shelf.icon), color: shelfColor, size: 22),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: hasDescription
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: [
                  Text(
                    shelf.name,
                    style: typeScale.titleLarge.copyWith(
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (hasDescription)
                    Text(
                      shelf.description!,
                      style: typeScale.bodySmall.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ).paddingOnly(top: AppSpacing.xxs),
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
          const SizedBox(height: AppSpacing.sm),
          ShelfPreview(
            shelfColor: shelfColor,
            previewFics: shelfData.previewFics,
            totalFics: stats.ficCount,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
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
                      color: scheme.emphasis,
                    ),
                ],
              ).expanded(),
              Icon(
                M3EIcons.chevron_right,
                size: 20,
                color: scheme.onSurfaceVariant.alphaPercent(60),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
