import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:ficshelf/routes/router.gr.dart';
import 'package:intl/intl.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';

class LibraryItem extends StatelessWidget {
  final Fic fic;
  final bool first;
  final bool last;

  const LibraryItem({super.key, required this.fic, this.first = false, this.last = false});

  @override
  Widget build(BuildContext context) {
    final semanticColors = context.semanticColors;

    AppSemanticColorRole statusRole() {
      return switch (fic.readStatus) {
        ReadStatus.reading => semanticColors.reading,
        ReadStatus.finished => semanticColors.finished,
        ReadStatus.abandoned => semanticColors.abandoned,
        _ => AppSemanticColorRole(
          color: context.onSurfaceVariant,
          onColor: context.surface,
          container: context.onSurface.alphaPercent(5),
          onContainer: context.onSurface,
        ),
      };
    }

    final statusColors = statusRole();
    final isTonalStatus =
        fic.readStatus == .reading || fic.readStatus == .finished || fic.readStatus == .abandoned;

    return Material(
      color: context.surfaceContainerLow,
      borderRadius: first
          ? const BorderRadius.only(
              topLeft: .circular(AppRadius.md),
              topRight: .circular(AppRadius.md),
              bottomLeft: .circular(AppRadius.xs),
              bottomRight: .circular(AppRadius.xs),
            )
          : last
          ? const BorderRadius.only(
              topLeft: .circular(AppRadius.xs),
              topRight: .circular(AppRadius.xs),
              bottomLeft: .circular(AppRadius.md),
              bottomRight: .circular(AppRadius.md),
            )
          : BorderRadius.circular(AppSpacing.xs + AppSpacing.xxs),
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: () {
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
                    style: context.titleMedium?.copyWith(fontWeight: .bold),
                    maxLines: 2,
                    overflow: .ellipsis,
                  ),
                  Text(
                    fic.author,
                    style: context.bodySmall?.copyWith(color: semanticColors.metadata.color),
                    maxLines: 1,
                    overflow: .ellipsis,
                  ),
                  if (fic.description != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      fic.description!,
                      maxLines: 2,
                      style: context.bodySmall?.copyWith(color: context.onSurfaceVariant),
                      overflow: .ellipsis,
                    ).expanded(),
                  ],
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.library_books, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        '${NumberFormat.compact().format(fic.words)} words',
                        style: context.bodySmall?.copyWith(
                          color: context.onSurfaceVariant,
                          fontSize: AppTypeScale.caption,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const .symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: statusColors.container,
                          borderRadius: .circular(4),
                          boxShadow: isTonalStatus
                              ? [
                                  BoxShadow(
                                    color: statusColors.color.alphaPercent(32),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          fic.readStatus.label.toUpperCase(),
                          style: context.bodySmall?.copyWith(
                            fontSize: AppTypeScale.micro,
                            fontWeight: .bold,
                            color: statusColors.onContainer,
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
      ),
    ).paddingSymmetric(horizontal: 8, vertical: 1.5);
  }
}
