import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/details/widgets/metadata_card_cells.dart';
import 'package:ficshelf/features/details/widgets/metadata_loading.dart';
import 'package:ficshelf/features/details/widgets/metadata_source_card.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class DetailsMetadataSection extends StatelessWidget {
  const new({required this.isLoading, required this.fic, required this.onOpenSource, super.key});
  final bool isLoading;
  final Fic? fic;
  final Future<void> Function(String url) onOpenSource;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        const AppSectionHeader(title: 'More Details'),
        Column(
          crossAxisAlignment: .stretch,
          children: [
            if (isLoading)
              const MetadataLoading()
            else ...[
              MetadataDatePills(
                created: _formatDate(fic!.createdAt),
                added: _formatDate(fic!.addedAt),
              ),
              if (fic!.source != null) MetadataSourceCard(fic: fic!, onOpenSource: onOpenSource),
            ],
          ],
        ).paddingHorizontal(AppSpacing.lg),
      ],
    );
  }

  String _formatDate(DateTime? value) {
    if (value == null) return 'Unknown';
    return DateFormat.yMMMd().format(value.toLocal());
  }
}
