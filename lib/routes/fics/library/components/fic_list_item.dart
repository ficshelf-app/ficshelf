import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/fic_cover.dart';
import 'package:ficshelf/database/database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:intl/intl.dart';

class FicListItem extends StatelessWidget {
  final Fic fic;
  final bool first;
  final bool last;

  const FicListItem({super.key, required this.fic, this.first = false, this.last = false});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.surfaceContainerLow,
      borderRadius: first
          ? const BorderRadius.only(
              topLeft: .circular(12),
              topRight: .circular(12),
              bottomLeft: .circular(4),
              bottomRight: .circular(4),
            )
          : last
          ? const BorderRadius.only(
              topLeft: .circular(4),
              topRight: .circular(4),
              bottomLeft: .circular(12),
              bottomRight: .circular(12),
            )
          : BorderRadius.circular(6),
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: () {
          FocusScope.of(context).unfocus();
          context.router.push(FicDetailsRoute(ficId: fic.id));
        },
        child:
            Row(
                  crossAxisAlignment: .start,
                  children: [
                    FicCover(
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
                              Expanded(
                                child: Text(
                                  fic.description!,
                                  maxLines: 2,
                                  style: context.bodySmall?.copyWith(
                                    color: context.onSurfaceVariant,
                                  ),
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
                                  padding: const .symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: switch (fic.readStatus) {
                                      .unread => context.onSurface.withAlpha(13),
                                      .reading => context.primaryContainer,
                                      .finished => context.inversePrimary.withAlpha(116),
                                      _ => context.onSurface.withAlpha(13),
                                    },
                                    borderRadius: .circular(4),
                                    boxShadow:
                                        fic.readStatus != .unread && fic.readStatus != .abandoned
                                        ? [
                                            BoxShadow(
                                              color:
                                                  (fic.readStatus == .reading
                                                          ? context.primary
                                                          : context.inversePrimary)
                                                      .withValues(alpha: 0.3),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Text(
                                    fic.readStatus.label.toUpperCase(),
                                    style: context.bodySmall?.copyWith(
                                      fontSize: 9,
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
                      ),
                    ),
                  ],
                )
                .paddingAll(12)
                .animate(onPlay: (controller) => controller.repeat(reverse: true))
                .shimmer(duration: 2.seconds, color: context.primary.withAlpha(20)),
      ),
    ).paddingSymmetric(horizontal: 8, vertical: 1.5);
  }
}
