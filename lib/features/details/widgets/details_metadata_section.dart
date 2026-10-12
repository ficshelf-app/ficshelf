import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';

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
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(
          'More Details',
          style: typeScale.titleMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: scheme.onSurface,
          ),
        ).paddingHorizontal(AppSpacing.md),
        const SizedBox(height: AppSpacing.sm),
        if (isLoading)
          const MetadataLoading()
        else ...[
          MetadataStatsBand(
            words: fic!.words,
            chapters: fic!.chapters?.toString() ?? 'Unknown',
          ).paddingHorizontal(AppSpacing.md),
          const SizedBox(height: AppSpacing.xs + 2),
          MetadataStatusHero(
            label: "Status",
            value: fic!.status.label,
            icon: switch (fic!.status) {
              .complete => M3EIcons.done_rounded,
              .ongoing => M3EIcons.autorenew_rounded,
            },
          ).paddingHorizontal(AppSpacing.md),
          const SizedBox(height: AppSpacing.xs + 2),
          MetadataDatePills(
            created: _formatDate(fic!.createdAt),
            updated: _formatDate(fic!.updatedAt),
            added: _formatDate(fic!.addedAt),
          ).paddingHorizontal(AppSpacing.md),
          if (fic!.source != null)
            MetadataSourceCard(
              fic: fic!,
              onOpenSource: onOpenSource,
            ).paddingHorizontal(AppSpacing.xs),
        ],
      ],
    );
  }

  String _formatDate(DateTime? value) {
    if (value == null) return "Unknown";
    return DateFormat.yMMMd().format(value.toLocal());
  }
}
