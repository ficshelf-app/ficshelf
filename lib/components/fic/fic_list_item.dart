import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/fic/fic_cover_image.dart';
import 'package:ficshelf/models/fic.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class FicListItem extends StatelessWidget {
  final Fic fic;
  final bool first;

  const FicListItem({super.key, required this.fic, this.first = false});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.surfaceContainerLow,
      borderRadius: first
          ? const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(6),
              bottomRight: Radius.circular(6),
            )
          : BorderRadius.circular(6),
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: () {
          GoRouterHelper(context).push('/fic/${fic.id}', extra: fic);
        },
        child: Row(
          crossAxisAlignment: .start,
          children: [
            FicCoverImage(
              title: fic.title,
              author: fic.author,
              width: 80,
              height: 120,
              titleFontSize: 10,
              authorFontSize: 8,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 120,
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(
                      fic.title,
                      style: context.bodyMedium?.copyWith(fontWeight: .bold),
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
                      Expanded(
                        child: Text(
                          fic.description!,
                          maxLines: 2,
                          style: context.bodySmall?.copyWith(color: context.onSurfaceVariant),
                          overflow: .ellipsis,
                        ),
                      ),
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
                            fontSize: 10,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: switch (fic.readStatus) {
                              .unread => context.onSurface.withAlpha(13),
                              .reading => context.primaryContainer,
                              .finished => context.inversePrimary.withAlpha(116),
                              _ => context.onSurface.withAlpha(13),
                            },
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            fic.readStatus.label.toUpperCase(),
                            style: context.bodySmall?.copyWith(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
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
              ),
            ),
          ],
        ).paddingAll(12),
      ),
    ).paddingSymmetric(horizontal: 8, vertical: 1.5);
  }
}
