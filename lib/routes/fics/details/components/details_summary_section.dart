import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/components/custom/custom_filter_sheet.dart';
import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;
import 'package:ficshelf/models/fic_status.dart';
import 'package:ficshelf/models/read_status.dart';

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

@widgetbook.UseCase(name: 'Default', type: DetailsSummarySection)
Widget buildDetailsSummarySectionUseCase(BuildContext context) {
  return DetailsSummarySection(
    isLoading: false,
    fic: Fic(
      id: '1',
      title: 'Sample',
      author: 'Author',
      words: 1000,
      status: FicStatus.complete,
      readStatus: ReadStatus.finished,
      description:
          'Hermione Granger is a prisoner of war. Lord Voldemort has won. '
          'She is given to High Reeve Draco Malfoy as a prize. '
          'But there is a secret she carries, a secret that could change everything.',
      tags: '[]',
      isDeleted: false,
      addedAt: DateTime.now().toUtc(),
      modifiedAt: DateTime.now().toUtc(),
    ),
  );
}
