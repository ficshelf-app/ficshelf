import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DetailsTagsSection extends StatelessWidget {
  final bool isLoading;
  final List<String> tags;
  final void Function(String tag) onTagTapped;

  const DetailsTagsSection({
    super.key,
    required this.isLoading,
    required this.tags,
    required this.onTagTapped,
  });

  @override
  Widget build(BuildContext context) {
    if (!isLoading && tags.isEmpty) return const SizedBox.shrink();

    final scheme = M3ETheme.of(context).colorScheme;

    return AppSection(
      header: AppSectionHeader(title: tags.isNotEmpty ? "Tags (${tags.length})" : "Tags"),
      child: M3ECard(
        variant: .filled,
        color: scheme.surfaceContainerLow,
        borderRadius: M3EShapes.radiusLarge,
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            isLoading
                ? const Wrap(
                    spacing: AppSpacing.xs,
                    children: [
                      CustomShimmer(height: 24, width: 80, radius: 16),
                      CustomShimmer(height: 24, width: 60, radius: 16),
                      CustomShimmer(height: 24, width: 100, radius: 16),
                    ],
                  )
                : Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final tag in tags)
                        M3EChip(type: .assist, label: tag, onPressed: () => onTagTapped(tag)),
                    ],
                  ),
          ],
        ).paddingVertical(AppSpacing.md),
      ).paddingHorizontal(AppSpacing.sm),
    );
  }
}
