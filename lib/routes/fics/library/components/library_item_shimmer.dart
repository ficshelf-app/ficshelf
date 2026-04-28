import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:flutter/material.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

class LibraryItemShimmer extends StatelessWidget {
  final bool first;
  final bool last;

  const LibraryItemShimmer({super.key, this.first = false, this.last = false});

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

@widgetbook.UseCase(name: 'Default', type: LibraryItemShimmer)
Widget buildLibraryItemShimmerUseCase(BuildContext context) {
  return const LibraryItemShimmer();
}

