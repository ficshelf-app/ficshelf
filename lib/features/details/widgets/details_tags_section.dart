import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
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

    return AppSection(
      header: const AppSectionHeader(title: "Tags"),
      child: Card(
        margin: const .symmetric(horizontal: AppSpacing.sm),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: .circular(AppRadius.md)),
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
                        ActionChip(
                          label: Text(tag, style: const TextStyle(fontSize: AppTypeScale.label)),
                          labelStyle: context.bodySmall?.copyWith(
                            color: context.semanticColors.metadata.color,
                          ),
                          onPressed: () => onTagTapped(tag),
                          visualDensity: .compact,
                          materialTapTargetSize: .shrinkWrap,
                          side: .none,
                          padding: const .symmetric(horizontal: AppSpacing.xs, vertical: 0),
                          backgroundColor: context.surface.alphaPercent(59),
                        ),
                    ],
                  ),
          ],
        ).paddingAll(AppSpacing.md),
      ),
    );
  }
}
