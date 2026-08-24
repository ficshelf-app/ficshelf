import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/details/widgets/metadata_card_cells.dart';
import 'package:ficshelf/features/details/widgets/metadata_loading.dart';
import 'package:ficshelf/features/details/widgets/metadata_source_card.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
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
    final scheme = M3ETheme.of(context).colorScheme;

    return AppSection(
      header: const AppSectionHeader(title: "More Details", subtitle: "Additional info"),
      child: M3ECard(
        variant: .filled,
        color: scheme.surfaceContainerLow,
        borderRadius: M3EShapes.radiusLarge,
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
                        icon: M3EIcons.notes_rounded,
                      ).expanded(),
                      const SizedBox(width: AppSpacing.sm),
                      MetadataStatCard(
                        label: "Chapters",
                        value: fic!.chapters?.toString() ?? "Unknown",
                        icon: M3EIcons.format_list_numbered_rounded,
                      ).expanded(),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  MetadataHeroStat(
                    label: "Status",
                    value: fic!.status.label,
                    icon: switch (fic!.status) {
                      .complete => M3EIcons.done_rounded,
                      .ongoing => M3EIcons.autorenew_rounded,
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
      ).paddingHorizontal(AppSpacing.sm),
    );
  }

  String _formatDate(DateTime? value) {
    if (value == null) return "Unknown";
    return DateFormat.yMMMd().format(value.toLocal());
  }
}
