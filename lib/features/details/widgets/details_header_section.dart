import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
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
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;
    final shelfTone = scheme.secondary;
    final shelfControls = shelves.isNotEmpty
        ? Wrap(
            spacing: 8,
            runSpacing: 8,
            children: shelves.map((shelf) {
              final color = ShelfColors.parseColor(shelf.color);
              return M3EChip(
                type: .assist,
                leading: Icon(ShelfIcons.getIcon(shelf.icon), size: 16, color: color ?? shelfTone),
                label: shelf.name,
                onPressed: manageShelves,
              );
            }).toList(),
          )
        : M3EChip(
            type: .assist,
            leading: const Icon(M3EIcons.add_rounded, size: 16),
            label: 'Add to Shelf',
            onPressed: manageShelves,
            elevated: true,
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
                    style: typeScale.headlineSmall.copyWith(fontWeight: .bold, height: 1.05),
                    maxLines: 3,
                    overflow: .ellipsis,
                  ),
                  InkWell(
                    onTap: () {
                      context.router.replace(LibraryRoute(q: fic!.author));
                    },
                    child: Text(
                      fic!.author,
                      style: typeScale.bodyLarge.copyWith(color: scheme.onSurfaceVariant),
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
