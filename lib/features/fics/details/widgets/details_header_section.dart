import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/routes/router.gr.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class DetailsHeaderSection extends StatelessWidget {
  final bool isLoading;
  final Fic? fic;
  final List<Shelf> shelves;
  final VoidCallback manageShelves;

  const DetailsHeaderSection({
    super.key,
    required this.isLoading,
    required this.fic,
    required this.shelves,
    required this.manageShelves,
  });

  @override
  Widget build(BuildContext context) {
    final shelfTone = context.semanticColors.shelf;
    final shelfControls = shelves.isNotEmpty
        ? Wrap(
            spacing: 8,
            runSpacing: 8,
            children: shelves.map((shelf) {
              final color = ShelfColors.parseColor(shelf.color);
              return ActionChip(
                avatar: Icon(
                  ShelfIcons.getIcon(shelf.icon),
                  size: 16,
                  color: color ?? shelfTone.color,
                ),
                label: Text(
                  shelf.name,
                  style: context.bodyMedium?.copyWith(fontWeight: .w500, color: context.onSurface),
                ),
                onPressed: manageShelves,
                backgroundColor: context.surface,
                side: BorderSide(
                  color: color?.alphaPercent(30) ?? context.outline.alphaPercent(30),
                ),
                shape: RoundedRectangleBorder(borderRadius: .circular(12)),
              );
            }).toList(),
          )
        : ActionChip(
            avatar: Icon(Icons.add_rounded, size: 16, color: shelfTone.color),
            label: Text(
              'Add to Shelf',
              style: context.bodyMedium?.copyWith(color: shelfTone.color, fontWeight: .w500),
            ),
            onPressed: manageShelves,
            backgroundColor: context.surfaceContainerLow,
            side: BorderSide(color: shelfTone.color.alphaPercent(24)),
            shape: RoundedRectangleBorder(borderRadius: .circular(12)),
          );

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Row(
          crossAxisAlignment: .center,
          children: [
            isLoading
                ? const CustomShimmer(width: 140, height: 210, radius: 8)
                : FicCover(
                        fic: fic!,
                        width: 140,
                        height: 210,
                        titleFontSize: 16,
                        authorFontSize: 12,
                      )
                      .animate(onPlay: (controller) => controller.repeat(count: 3))
                      .shimmer(
                        delay: 3.seconds,
                        duration: 2.seconds,
                        color: context.primary.alphaPercent(8),
                        angle: 45,
                      ),
            const SizedBox(width: 20),
            if (isLoading)
              const Column(
                crossAxisAlignment: .start,
                children: [
                  CustomShimmer(height: 28, width: 160, radius: 8),
                  SizedBox(height: 10),
                  CustomShimmer(height: 18, width: 110, radius: 8),
                  SizedBox(height: 18),
                  CustomShimmer(height: 36, width: 132, radius: 18),
                ],
              ).expanded()
            else if (fic != null)
              Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    fic!.title,
                    style: context.titleLarge?.copyWith(fontWeight: .bold, height: 1.05),
                    maxLines: 3,
                    overflow: .ellipsis,
                  ),
                  InkWell(
                    onTap: () {
                      context.router.replace(LibraryRoute(q: fic!.author));
                    },
                    child: Text(
                      fic!.author,
                      style: context.bodyLarge?.copyWith(color: context.onSurfaceVariant),
                    ),
                  ).paddingOnly(top: 10),
                  shelfControls.paddingOnly(top: 18),
                ],
              ).expanded(),
          ],
        ),
      ],
    ).paddingSymmetric(horizontal: 24, vertical: 24);
  }
}
