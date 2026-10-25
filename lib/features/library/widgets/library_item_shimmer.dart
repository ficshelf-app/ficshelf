import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/features/library/widgets/library_item.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LibraryItemShimmer extends StatelessWidget {
  const new({required this.position, super.key});
  final M3ECardPosition position;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: LibraryItem.margin,
      child: M3ECard(
        borderRadius: LibraryItem.radiusFor(position),
        padding: EdgeInsets.zero,
        child: Row(
          crossAxisAlignment: .start,
          children: [
            FicCover.placeholder(LibraryItem.coverWidth),
            const SizedBox(width: LibraryItem.padding),
            SizedBox(
              height: FicCover.heightFor(LibraryItem.coverWidth),
              child: Column(
                crossAxisAlignment: .start,
                spacing: AppSpacing.xs,
                children: [
                  const CustomShimmer(height: 16, width: .infinity),
                  const CustomShimmer(height: 12, width: 120),
                  const Column(
                    crossAxisAlignment: .start,
                    spacing: AppSpacing.xs,
                    children: [
                      CustomShimmer(height: 10, width: .infinity),
                      CustomShimmer(height: 10, width: 200),
                    ],
                  ).expanded(),
                  const Row(
                    children: [
                      CustomShimmer(height: 12, width: 60),
                      Spacer(),
                      CustomShimmer(height: 18, width: 60, radius: AppRadius.xs),
                    ],
                  ),
                ],
              ),
            ).expanded(),
          ],
        ).paddingAll(LibraryItem.padding),
      ),
    );
  }
}
