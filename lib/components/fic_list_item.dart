import 'package:awesome_extensions/awesome_extensions_dart.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/models/fic.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:fic_tracker/components/fic_cover_image.dart'; // Import FicCoverImage

class FicListItem extends StatelessWidget {
  final Fic fic;

  const FicListItem({super.key, required this.fic});

  Color _getReadStatusColor(BuildContext context, String readStatus) {
    switch (readStatus) {
      case 'unread':
        return context.onSurface.withAlpha(13);
      case 'in-progress':
        return Colors.blue.shade300.withAlpha(80);
      case 'finished':
        return context.inversePrimary.withAlpha(116);
      default:
        return context.onSurface.withAlpha(13);
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        GoRouterHelper(context).push('/fic/${fic.id}', extra: fic);
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FicCoverImage(
            title: fic.title,
            author: fic.author,
            width: 105,
            height: 150,
            titleFontSize: 11,
            authorFontSize: 9,
          ).paddingLTRB(0, 0, 0, 12),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 150,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fic.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'by ${fic.author}',
                    style: context.bodyMedium?.copyWith(
                      color: context.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (fic.description != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      fic.description!,
                      maxLines: 3,
                      style: context.bodySmall,
                      overflow: .ellipsis,
                    ),
                  ],
                  const Spacer(),
                  Row(
                    children: [
                      Icon(
                        Icons.library_books,
                        size: 16,
                        color: context.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${NumberFormat.decimalPattern().format(fic.words)} words',
                        style: context.bodySmall,
                      ),
                      const Spacer(),
                      Chip(
                        label: Text(
                          fic.readStatus.replaceAll("-", " ").capitalize,
                        ),
                        visualDensity: VisualDensity.compact,
                        labelStyle: context.bodySmall,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(1000),
                          side: BorderSide.none,
                        ),
                        backgroundColor: _getReadStatusColor(
                          context,
                          fic.readStatus,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ).paddingLTRB(12.0, 12.0, 12.0, 0),
    );
  }
}
