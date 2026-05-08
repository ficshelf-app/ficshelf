import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/fic_cover.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:intl/intl.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;
import 'package:ficshelf/models/fic_status.dart';
import 'package:ficshelf/models/read_status.dart';

class LibraryItem extends StatelessWidget {
  final Fic fic;
  final bool first;
  final bool last;

  const LibraryItem({super.key, required this.fic, this.first = false, this.last = false});

  @override
  Widget build(BuildContext context) {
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
                    style: context.bodySmall?.copyWith(color: context.primary),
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
                          color: switch (fic.readStatus) {
                            .unread => context.onSurface.alphaPercent(5),
                            .reading => context.primaryContainer,
                            .finished => context.inversePrimary.alphaPercent(45),
                            _ => context.onSurface.alphaPercent(5),
                          },
                          borderRadius: .circular(4),
                          boxShadow: fic.readStatus != .unread && fic.readStatus != .abandoned
                              ? [
                                  BoxShadow(
                                    color:
                                        (fic.readStatus == .reading
                                                ? context.primary
                                                : context.inversePrimary)
                                            .alphaPercent(50),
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
                            color: switch (fic.readStatus) {
                              .reading => context.onPrimaryContainer,
                              _ => null,
                            },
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

@widgetbook.UseCase(name: 'Default', type: LibraryItem)
Widget buildLibraryItemUseCase(BuildContext context) {
  return LibraryItem(
    fic: Fic(
      id: '1',
      title: 'The debt of time',
      author: 'ShayaLonnie',
      words: 700000,
      description:
          'When Hermione finds herself in 1971, she has no idea how she got there '
          'or how she is going to get back. She only knows that she has to survive.',
      status: FicStatus.complete,
      readStatus: ReadStatus.reading,
      tags: '[]',
      isDeleted: false,
      addedAt: DateTime.now().toUtc(),
      modifiedAt: DateTime.now().toUtc(),
    ),
  );
}
