import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/domain/read_status_widgets.dart';
import 'package:ficshelf/core/widgets/domain/refresh_update_badge.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LibraryItemSummary extends StatelessWidget {
  const new({required this.fic, this.update, this.descriptionMaxLines, super.key});

  static final _wordCountFormat = NumberFormat.compact();

  final Fic fic;
  final RefreshUpdate? update;
  final int? descriptionMaxLines;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          fic.title,
          style: theme.typography.emphasized.titleMedium.copyWith(color: scheme.onSurface),
          maxLines: 2,
          overflow: .ellipsis,
        ),
        Text(
          fic.author,
          style: theme.typeScale.bodySmall.copyWith(color: scheme.onSurface.alphaPercent(75)),
          maxLines: 1,
          overflow: .ellipsis,
        ),
        if (fic.description case final description?) ...[
          const SizedBox(height: AppSpacing.xs),
          if (descriptionMaxLines case final maxLines?)
            Text(
              description,
              maxLines: maxLines,
              style: theme.typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
              overflow: .ellipsis,
            ).expanded()
          else
            Text(
              description,
              style: theme.typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
            ),
        ],
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Icon(M3EIcons.library_books, size: AppIconSize.sm, color: scheme.onSurfaceVariant),
            const SizedBox(width: AppSpacing.xs),
            Text(
              '${_wordCountFormat.format(fic.words)} words',
              style: theme.typeScale.bodySmall.copyWith(
                color: scheme.onSurfaceVariant,
                fontSize: AppTypeScale.caption,
              ),
              maxLines: 1,
              overflow: .ellipsis,
            ).expanded(),
            if (update case final update?) ...[
              RefreshUpdateBadge(update),
              const SizedBox(width: AppSpacing.xs),
            ],
            ReadStatusPill(fic.readStatus),
          ],
        ),
      ],
    );
  }
}
