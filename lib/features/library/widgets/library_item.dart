import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/navigation/cover_flight.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/core/widgets/domain/refresh_update_badge.dart';
import 'package:ficshelf/core/widgets/status_pill.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LibraryItem extends HookWidget {
  const new({required this.fic, required this.position, this.update, super.key});
  static final _wordCountFormat = NumberFormat.compact();

  static const double coverWidth = 80;
  static const double padding = AppSpacing.md;
  static const EdgeInsets margin = .symmetric(
    horizontal: AppSpacing.sm,
    vertical: AppSpacing.xxs / 2,
  );

  static BorderRadius radiusFor(M3ECardPosition position) => calculateCardRadius(
    position: position,
    outerRadius: M3EListCardListTheme.defaultOuterRadius,
    innerRadius: AppRadius.cornerJoin,
  );

  final Fic fic;
  final M3ECardPosition position;
  final RefreshUpdate? update;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final coverKey = useMemoized(GlobalKey.new);

    final statusTone = switch (fic.readStatus) {
      .reading => scheme.emphasis,
      .finished => scheme.success,
      .abandoned => scheme.danger,
      _ => null,
    };

    return Padding(
      padding: margin,
      child: M3ECard(
        borderRadius: radiusFor(position),
        padding: EdgeInsets.zero,
        onPressed: () {
          FocusScope.of(context).unfocus();
          pushDetailsWithCover(context, fic: fic, coverKey: coverKey);
        },
        child: Row(
          crossAxisAlignment: .start,
          children: [
            KeyedSubtree(
              key: coverKey,
              child: FicCover(fic: fic),
            ),
            const SizedBox(width: padding),
            SizedBox(
              height: FicCover.heightFor(coverWidth),
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    fic.title,
                    style: theme.typography.emphasized.titleMedium.copyWith(
                      color: scheme.onSurface,
                    ),
                    maxLines: 2,
                    overflow: .ellipsis,
                  ),
                  Text(
                    fic.author,
                    style: theme.typeScale.bodySmall.copyWith(
                      color: scheme.onSurface.alphaPercent(75),
                    ),
                    maxLines: 1,
                    overflow: .ellipsis,
                  ),
                  if (fic.description != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      fic.description!,
                      maxLines: 2,
                      style: theme.typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                      overflow: .ellipsis,
                    ).expanded(),
                  ],
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Icon(
                        M3EIcons.library_books,
                        size: AppIconSize.sm,
                        color: scheme.onSurfaceVariant,
                      ),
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
                      StatusPill(
                        label: fic.readStatus.label,
                        color: statusTone ?? scheme.onSurface,
                        background: statusTone == null ? scheme.onSurface.alphaPercent(5) : null,
                      ),
                    ],
                  ),
                ],
              ),
            ).expanded(),
          ],
        ).paddingAll(padding),
      ),
    );
  }
}
