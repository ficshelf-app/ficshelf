import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:material_ui/material_ui.dart';

class ShelfPreview extends StatelessWidget {
  final Color shelfColor;
  final List<Fic> previewFics;

  const ShelfPreview({super.key, required this.shelfColor, required this.previewFics});

  @override
  Widget build(BuildContext context) {
    if (previewFics.isEmpty) {
      return SizedBox(
        height: 176,
        child: Column(
          mainAxisAlignment: .center,
          children: [
            Icon(Icons.menu_book_rounded, color: shelfColor.alphaPercent(75), size: 28),
            Text(
              'No fics on this shelf yet',
              style: context.bodyMedium?.copyWith(color: context.onSurfaceVariant),
            ).paddingOnly(top: AppSpacing.sm),
          ],
        ),
      );
    }

    return SizedBox(
      height: 176,
      child: Stack(
        children: [
          Positioned(
            left: 10,
            right: 10,
            bottom: 10,
            child: Container(
              height: 10,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [shelfColor.darken(10), shelfColor.darken(28)]),
                borderRadius: .circular(999),
                boxShadow: [
                  BoxShadow(
                    color: shelfColor.alphaPercent(18),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final visibleFics = previewFics.take(3).toList();
                final count = visibleFics.length.clamp(1, 3);
                const horizontalPadding = AppSpacing.md;
                const gap = AppSpacing.sm;
                final totalGap = gap * (count - 1);
                final maxWidth =
                    (constraints.maxWidth - (horizontalPadding * 2) - totalGap) / count;
                final coverWidth = maxWidth.clamp(76.0, 102.0);
                final totalWidth = (coverWidth * count) + totalGap;
                final startX = (constraints.maxWidth - totalWidth) / 2;
                final coverHeight = coverWidth * 1.52;

                return Stack(
                  children: visibleFics.indexed.map((entry) {
                    final index = entry.$1;
                    final fic = entry.$2;

                    return Positioned(
                      left: startX + (index * (coverWidth + gap)),
                      bottom: 16,
                      child: FicCover(
                        fic: fic,
                        width: coverWidth,
                        height: coverHeight,
                        titleFontSize: AppTypeScale.caption,
                        authorFontSize: AppTypeScale.tiny,
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
