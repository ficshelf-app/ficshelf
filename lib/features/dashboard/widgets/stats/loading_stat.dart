import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_ui/material_ui.dart';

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
