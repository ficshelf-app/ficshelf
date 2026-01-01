import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/display/custom_shimmer.dart';
import 'package:ficshelf/components/fic/fic_cover_shimmer.dart';
import 'package:flutter/material.dart';

class FicListItemShimmer extends StatelessWidget {
  const FicListItemShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: .start,
      children: [
        const FicCoverShimmer(width: 105, height: 160).paddingLTRB(0, 0, 0, 12),
        const SizedBox(width: 12),
        const Expanded(
          child: SizedBox(
            height: 160,
            child: Column(
              crossAxisAlignment: .start,
              children: [
                CustomShimmer(height: 20, width: .infinity),
                SizedBox(height: 8),
                CustomShimmer(height: 16, width: 150),
                SizedBox(height: 12),
                CustomShimmer(height: 12, width: .infinity),
                SizedBox(height: 4),
                CustomShimmer(height: 12, width: .infinity),
                SizedBox(height: 4),
                CustomShimmer(height: 12, width: 200),
                Spacer(),
                Row(
                  children: [
                    CustomShimmer(height: 16, width: 100),
                    Spacer(),
                    CustomShimmer(height: 24, width: 80, radius: 1000),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    ).paddingLTRB(8.0, 12.0, 8.0, 0);
  }
}
