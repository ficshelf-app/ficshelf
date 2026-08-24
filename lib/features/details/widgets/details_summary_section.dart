import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/custom_filter_sheet.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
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
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    useRootNavigator: true,
                    builder: (context) => CustomFilterSheet(
                      title: "Summary",
                      child: Text(fic!.description!, style: context.bodyMedium),
                    ),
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
