import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:material_ui/material_ui.dart';

class MetadataLoading extends StatelessWidget {
  const MetadataLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(
          child: CustomShimmer(height: 64, width: .infinity, radius: AppRadius.lg),
        ),
        SizedBox(width: AppSpacing.sm),
        Expanded(
          child: CustomShimmer(height: 64, width: .infinity, radius: AppRadius.lg),
        ),
      ],
    );
  }
}
