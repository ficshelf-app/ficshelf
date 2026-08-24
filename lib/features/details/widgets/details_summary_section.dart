import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DetailsSummarySection extends StatelessWidget {
  final bool isLoading;
  final Fic? fic;

  const DetailsSummarySection({super.key, required this.isLoading, required this.fic});

  @override
  Widget build(BuildContext context) {
    if (!isLoading && (fic?.description?.isEmpty ?? true)) {
      return const SizedBox.shrink();
    }
    final metadataTone = context.semanticColors.metadata;

    return AppSection(
      header: AppSectionHeader(
        title: "Summary",
        action: isLoading
            ? null
            : ActionChip(
                padding: const .symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                materialTapTargetSize: .shrinkWrap,
                label: Text(
                  "View All",
                  style: TextStyle(fontSize: AppTypeScale.compact, color: metadataTone.color),
                ),
                onPressed: () {
                  M3EBottomSheet.show(
                    context,
                    builder: (sheetContext) {
                      final theme = M3ETheme.of(sheetContext);
                      return M3ESurface(
                        child: Column(
                          mainAxisSize: .min,
                          crossAxisAlignment: .stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 4, 12),
                              child: Text(
                                'Summary',
                                style: theme.typeScale.headlineSmall.copyWith(
                                  fontWeight: .bold,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                              child: Text(
                                fic!.description ?? '',
                                style: theme.typeScale.bodyMedium.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
                visualDensity: .compact,
                side: .none,
                backgroundColor: context.surface.alphaPercent(59),
              ),
      ),
      child: Card(
        margin: const .symmetric(horizontal: AppSpacing.sm),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: .circular(AppRadius.md)),
        child:
            (isLoading
                    ? const Column(
                        crossAxisAlignment: .stretch,
                        spacing: AppSpacing.sm,
                        children: [
                          CustomShimmer(height: 14, width: .infinity),
                          CustomShimmer(height: 14, width: .infinity),
                          CustomShimmer(height: 14, width: 200),
                        ],
                      )
                    : Text(
                        fic!.description!,
                        maxLines: 5,
                        overflow: .ellipsis,
                        style: context.bodyMedium?.copyWith(color: context.onSurfaceVariant),
                      ))
                .paddingAll(AppSpacing.md),
      ),
    );
  }
}
