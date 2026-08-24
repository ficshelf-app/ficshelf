import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:ficshelf/features/shelves/widgets/shelf_meta_stat.dart';
import 'package:ficshelf/features/shelves/widgets/shelf_preview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';

class ShelfBrowseCard extends StatelessWidget {
  final ShelfBrowseData shelfData;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  const ShelfBrowseCard({
    super.key,
    required this.shelfData,
    required this.onTap,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final shelf = shelfData.stats.shelf;
    final hasDescription = shelf.description != null && shelf.description!.isNotEmpty;
    final shelfColor = ShelfColors.parseColor(shelf.color) ?? context.primary;
    final stats = shelfData.stats;
    final numberFormat = NumberFormat.compact();

    return Material(
      color: context.surfaceContainerLow,
      borderRadius: .circular(AppRadius.lg),
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: context.surfaceContainerLow,
            borderRadius: .circular(AppRadius.lg),
            border: Border.all(color: context.outline.alphaPercent(10)),
          ),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Row(
                crossAxisAlignment: hasDescription
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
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
                        style: context.titleMedium?.copyWith(
                          fontWeight: .w800,
                          color: context.onSurface,
                        ),
                      ),
                      if (hasDescription)
                        Text(
                          shelf.description!,
                          style: context.bodySmall?.copyWith(
                            color: context.onSurfaceVariant,
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: .ellipsis,
                        ).paddingOnly(top: AppSpacing.xs),
                    ],
                  ).expanded(),
                  IconButton(
                    onPressed: onEdit,
                    tooltip: 'Edit shelf',
                    style: IconButton.styleFrom(
                      foregroundColor: context.onSurfaceVariant,
                      backgroundColor: context.surface,
                      side: BorderSide(color: context.outline.alphaPercent(12)),
                      padding: const .all(10),
                      visualDensity: .compact,
                    ),
                    icon: const Icon(Icons.edit_rounded, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm + AppSpacing.xxs),
              Container(
                decoration: BoxDecoration(borderRadius: .circular(AppRadius.lg)),
                child: Column(
                  children: [
                    ShelfPreview(shelfColor: shelfColor, previewFics: shelfData.previewFics),
                    Container(height: 1, color: context.outline.alphaPercent(8)),
                    Column(
                      crossAxisAlignment: .start,
                      children: [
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
                        ),
                      ],
                    ).paddingSymmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm + AppSpacing.xxs,
                    ),
                  ],
                ),
              ),
            ],
          ).paddingAll(AppSpacing.md),
        ),
      ),
    ).animate().fadeIn(duration: 260.ms).slideY(begin: 0.04, curve: Curves.easeOutQuad);
  }
}
