import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/display/custom_shimmer.dart';
import 'package:ficshelf/components/fic/fic_cover_shimmer.dart';
import 'package:flutter/material.dart';

class FicListItemShimmer extends StatelessWidget {
  final bool first;
  final bool last;

  const FicListItemShimmer({super.key, this.first = false, this.last = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceContainerLow,
        borderRadius: first
            ? const BorderRadius.only(
                topLeft: .circular(16),
                topRight: .circular(16),
                bottomLeft: .circular(6),
                bottomRight: .circular(6),
              )
            : last
            ? const BorderRadius.only(
                topLeft: .circular(6),
                topRight: .circular(6),
                bottomLeft: .circular(16),
                bottomRight: .circular(16),
              )
            : BorderRadius.circular(6),
      ),
      child: const Row(
        crossAxisAlignment: .start,
        children: [
          FicCoverShimmer(width: 80, height: 120),
          SizedBox(width: 12),
          Expanded(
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
                  SizedBox(height: 4),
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
      ).paddingAll(12),
    ).paddingSymmetric(horizontal: 8, vertical: 1.5);
  }
}
