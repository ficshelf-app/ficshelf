import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/core/widgets/status_pill.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LibraryItem extends StatelessWidget {
  const new({required this.fic, required this.position, super.key});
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

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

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
          context.router.push(DetailsRoute(ficId: fic.id));
        },
        child: Row(
          crossAxisAlignment: .start,
          children: [
            FicCover(fic: fic),
            const SizedBox(width: padding),
            SizedBox(
              height: FicCover.heightFor(coverWidth),
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    fic.title,
                    style: theme.typeScale.titleMedium.copyWith(
                      fontWeight: .bold,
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
                      ),
                      const Spacer(),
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
