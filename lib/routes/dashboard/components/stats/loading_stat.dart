import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

class LoadingStat extends StatelessWidget {
  final String title;
  final IconData icon;

  const LoadingStat({super.key, required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: .zero,
      shape: RoundedRectangleBorder(borderRadius: .circular(AppRadius.md)),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Row(
            mainAxisAlignment: .spaceBetween,
            children: [
              Text(title, style: context.bodySmall?.copyWith(color: context.onSurfaceVariant)),
              Icon(icon, size: AppSpacing.lg, color: context.onSurfaceVariant.alphaPercent(59)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          const CustomShimmer(height: 24, width: 80),
          const SizedBox(height: AppSpacing.xs),
          const CustomShimmer(height: 12, width: 120),
        ],
      ).paddingAll(AppSpacing.lg),
    );
  }
}

@widgetbook.UseCase(name: 'Default', type: LoadingStat)
Widget buildLoadingStatUseCase(BuildContext context) {
  return const LoadingStat(title: 'Loading chapters', icon: Icons.downloading);
}

