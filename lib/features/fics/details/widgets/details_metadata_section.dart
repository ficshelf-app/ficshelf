import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/fics/details/widgets/metadata_card_cells.dart';
import 'package:ficshelf/features/fics/details/widgets/metadata_loading.dart';
import 'package:ficshelf/features/fics/details/widgets/metadata_source_card.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DetailsMetadataSection extends StatelessWidget {
  final bool isLoading;
  final Fic? fic;
  final Future<void> Function(String url) onOpenSource;

  const DetailsMetadataSection({
    super.key,
    required this.isLoading,
    required this.fic,
    required this.onOpenSource,
  });

  @override
  Widget build(BuildContext context) {
    final numberFormatter = NumberFormat.decimalPattern();

    return AppSection(
      header: const AppSectionHeader(title: "More Details", subtitle: "Additional info"),
      child: Card(
        margin: const .symmetric(horizontal: AppSpacing.sm),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: .circular(AppRadius.md)),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            if (isLoading)
              const MetadataLoading()
            else
              Column(
                crossAxisAlignment: .stretch,
                children: [
                  Row(
                    children: [
                      MetadataStatCard(
                        label: "Words",
                        value: numberFormatter.format(fic!.words),
                        icon: Icons.notes_rounded,
                      ).expanded(),
                      const SizedBox(width: AppSpacing.sm),
                      MetadataStatCard(
                        label: "Chapters",
                        value: fic!.chapters?.toString() ?? "Unknown",
                        icon: Icons.format_list_numbered_rounded,
                      ).expanded(),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  MetadataHeroStat(
                    label: "Status",
                    value: fic!.status.label,
                    icon: switch (fic!.status) {
                      .complete => Icons.done_rounded,
                      .ongoing => Icons.autorenew_rounded,
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      MetadataDateCard(
                        label: "Created",
                        value: _formatDate(fic!.createdAt),
                      ).expanded(),
                      const SizedBox(width: AppSpacing.sm),
                      MetadataDateCard(
                        label: "Updated",
                        value: _formatDate(fic!.updatedAt),
                      ).expanded(),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  MetadataDateCard(label: "Added", value: _formatDate(fic!.addedAt), isWide: true),
                  if (fic!.source != null)
                    MetadataSourceCard(fic: fic!, onOpenSource: onOpenSource),
                ],
              ),
          ],
        ).paddingAll(AppSpacing.md),
      ),
    );
  }

  String _formatDate(DateTime? value) {
    if (value == null) return "Unknown";
    return DateFormat.yMMMd().format(value.toLocal());
  }
}
