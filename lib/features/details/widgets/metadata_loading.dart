import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:material_ui/material_ui.dart';

class MetadataLoading extends StatelessWidget {
  const MetadataLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      spacing: AppSpacing.sm,
      children: [
        const CustomShimmer(
          height: 88,
          width: .infinity,
          radius: AppRadius.lg,
        ).paddingHorizontal(AppSpacing.sm),
        const CustomShimmer(
          height: 80,
          width: .infinity,
          radius: AppRadius.lg,
        ).paddingHorizontal(AppSpacing.sm),
        const Row(
          children: [
            Expanded(
              child: CustomShimmer(height: 64, width: .infinity, radius: AppRadius.lg),
            ),
            SizedBox(width: AppSpacing.xs),
            Expanded(
              child: CustomShimmer(height: 64, width: .infinity, radius: AppRadius.lg),
            ),
            SizedBox(width: AppSpacing.xs),
            Expanded(
              child: CustomShimmer(height: 64, width: .infinity, radius: AppRadius.lg),
            ),
          ],
        ).paddingHorizontal(AppSpacing.sm),
      ],
    );
  }
}
