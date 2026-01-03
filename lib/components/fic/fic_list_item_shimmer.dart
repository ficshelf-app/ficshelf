import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/display/custom_shimmer.dart';
import 'package:ficshelf/components/fic/fic_cover_shimmer.dart';
import 'package:flutter/material.dart';

class FicListItemShimmer extends StatelessWidget {
  const FicListItemShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: .start,
          children: [
            const FicCoverShimmer(width: 80, height: 120),
            const SizedBox(width: 12),
            const Expanded(
              child: SizedBox(
                height: 120,
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    CustomShimmer(height: 16, width: .infinity),
                    SizedBox(height: 6),
                    CustomShimmer(height: 12, width: 120),
                    SizedBox(height: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: .start,
                        children: [
                          CustomShimmer(height: 10, width: .infinity),
                          SizedBox(height: 4),
                          CustomShimmer(height: 10, width: 200),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        CustomShimmer(height: 12, width: 60),
                        Spacer(),
                        CustomShimmer(height: 18, width: 60, radius: 4),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
