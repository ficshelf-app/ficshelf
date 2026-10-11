import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ShelfPreview extends StatelessWidget {
  final Color shelfColor;
  final List<Fic> previewFics;
  final int totalFics;

  const ShelfPreview({
    super.key,
    required this.shelfColor,
    required this.previewFics,
    this.totalFics = 0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (previewFics.isEmpty) {
      return Container(
        height: 96,
        decoration: BoxDecoration(
          color: scheme.surfaceContainer.alphaPercent(50),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: scheme.outlineVariant.alphaPercent(30), width: 1),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.auto_stories_outlined,
              color: scheme.onSurfaceVariant.alphaPercent(60),
              size: 20,
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'No fics on this shelf yet',
              style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    final hasMore = totalFics > 3;
    final visibleFics = previewFics.take(3).toList();
    final moreCount = totalFics - visibleFics.length;

    return Container(
      height: 180,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.xs),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final count = visibleFics.length;
          final maxAvailableWidth = constraints.maxWidth;
          const gap = AppSpacing.sm;

          final targetWidth = switch (count) {
            1 => 108.0,
            2 => 100.0,
            _ =>
              hasMore
                  ? ((maxAvailableWidth - 52.0 - (gap * 3)) / 3).clamp(76.0, 92.0)
                  : ((maxAvailableWidth - (gap * 2)) / 3).clamp(84.0, 102.0),
          };
          final targetHeight = targetWidth * 1.52;

          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (int i = 0; i < visibleFics.length; i++) ...[
                if (i > 0) const SizedBox(width: gap),
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.alphaPercent(isDark ? 32 : 14),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: FicCover(fic: visibleFics[i], width: targetWidth, height: targetHeight),
                ),
              ],
              if (hasMore) ...[
                const SizedBox(width: gap),
                Container(
                  width: 52,
                  height: targetHeight,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.alphaPercent(65),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(color: scheme.outlineVariant.alphaPercent(35), width: 1),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '+$moreCount',
                        style: typeScale.titleMedium.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      Text(
                        'more',
                        style: typeScale.labelSmall.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
