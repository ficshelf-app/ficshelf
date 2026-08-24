import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LibraryItemShimmer extends StatelessWidget {
  final bool first;
  final bool last;

  const LibraryItemShimmer({super.key, this.first = false, this.last = false});

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.only(
      topLeft: Radius.circular(first ? 16 : 6),
      topRight: Radius.circular(first ? 16 : 6),
      bottomLeft: Radius.circular(last ? 16 : 6),
      bottomRight: Radius.circular(last ? 16 : 6),
    );

    return M3ECard(
      variant: M3ECardVariant.elevated,
      borderRadius: borderRadius,
      padding: EdgeInsets.zero,
      child: Row(
        crossAxisAlignment: .start,
        children: [
          const CustomShimmer(width: 80, height: 120, radius: 8),
          const SizedBox(width: 12),
          SizedBox(
            height: 120,
            child: Column(
              crossAxisAlignment: .start,
              children: [
                const CustomShimmer(height: 16, width: .infinity),
                const SizedBox(height: 6),
                const CustomShimmer(height: 12, width: 120),
                const SizedBox(height: 8),
                const Column(
                  crossAxisAlignment: .start,
                  children: [
                    CustomShimmer(height: 10, width: .infinity),
                    SizedBox(height: 4),
                    CustomShimmer(height: 10, width: 200),
                  ],
                ).expanded(),
                const SizedBox(height: 4),
                const Row(
                  children: [
                    CustomShimmer(height: 12, width: 60),
                    Spacer(),
                    CustomShimmer(height: 18, width: 60, radius: 4),
                  ],
                ),
              ],
            ),
          ).expanded(),
        ],
      ).paddingAll(12),
    ).paddingSymmetric(horizontal: 8, vertical: 1.5);
  }
}
