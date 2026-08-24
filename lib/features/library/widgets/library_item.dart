import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:intl/intl.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';

class LibraryItem extends StatelessWidget {
  final Fic fic;
  final bool first;
  final bool last;

  const LibraryItem({super.key, required this.fic, this.first = false, this.last = false});

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    Color statusColor() {
      return switch (fic.readStatus) {
        ReadStatus.reading => scheme.emphasis,
        ReadStatus.finished => scheme.success,
        ReadStatus.abandoned => scheme.danger,
        _ => scheme.onSurfaceVariant,
      };
    }

    final statusTone = statusColor();
    final isTonalStatus =
        fic.readStatus == .reading || fic.readStatus == .finished || fic.readStatus == .abandoned;

    final borderRadius = BorderRadius.only(
      topLeft: Radius.circular(first ? AppRadius.md : 6),
      topRight: Radius.circular(first ? AppRadius.md : 6),
      bottomLeft: Radius.circular(last ? AppRadius.md : 6),
      bottomRight: Radius.circular(last ? AppRadius.md : 6),
    );

    return M3ECard(
      variant: M3ECardVariant.elevated,
      borderRadius: borderRadius,
      padding: EdgeInsets.zero,
      onPressed: () {
        FocusScope.of(context).unfocus();
        context.router.push(DetailsRoute(ficId: fic.id));
      },
      child: Row(
        crossAxisAlignment: .start,
        children: [
          FicCover(
            fic: fic,
            width: 80,
            height: 120,
            titleFontSize: AppTypeScale.caption,
            authorFontSize: AppTypeScale.tiny,
          ),
          const SizedBox(width: AppSpacing.md),
          SizedBox(
            height: 120,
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
                  style: theme.typeScale.bodySmall.copyWith(color: scheme.tertiary),
                  maxLines: 1,
                  overflow: .ellipsis,
                ),
                if (fic.description != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    fic.description!,
                    maxLines: 2,
                    style: theme.typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                    overflow: .ellipsis,
                  ).expanded(),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(M3EIcons.library_books, size: 14, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text(
                      '${NumberFormat.compact().format(fic.words)} words',
                      style: theme.typeScale.bodySmall.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontSize: AppTypeScale.caption,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const .symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: isTonalStatus
                            ? statusTone.alphaPercent(15)
                            : scheme.onSurface.alphaPercent(5),
                        borderRadius: .circular(4),
                        boxShadow: isTonalStatus
                            ? [
                                BoxShadow(
                                  color: statusTone.alphaPercent(32),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        fic.readStatus.label.toUpperCase(),
                        style: theme.typeScale.bodySmall.copyWith(
                          fontSize: AppTypeScale.micro,
                          fontWeight: .bold,
                          color: isTonalStatus ? statusTone : scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ).expanded(),
        ],
      ).paddingAll(12),
    ).paddingSymmetric(horizontal: 8, vertical: 1.5);
  }
}
