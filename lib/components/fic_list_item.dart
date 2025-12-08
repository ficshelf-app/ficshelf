import 'package:fic_tracker/models/fic_doc.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:fic_tracker/components/fic_cover_image.dart'; // Import FicCoverImage

class FicListItem extends StatelessWidget {
  final FicDoc fic;

  const FicListItem({super.key, required this.fic});

  IconData _getReadStatusIcon(String readStatus) {
    switch (readStatus) {
      case 'unread':
        return Icons.bookmark_border;
      case 'in-progress':
        return Icons.bookmark;
      case 'finished':
        return Icons.check_circle_outline;
      default:
        return Icons.bookmark_border;
    }
  }

  Color _getReadStatusColor(String readStatus) {
    switch (readStatus) {
      case 'unread':
        return Colors.grey;
      case 'in-progress':
        return Colors.blue;
      case 'finished':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          context.push('/fic/${fic.id}', extra: fic);
        },
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FicCoverImage(
                title: fic.title,
                author: fic.author,
                width: 70, // Miniaturized width
                height: 100, // Miniaturized height
                titleFontSize: 8,
                authorFontSize: 6,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 100,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fic.title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'by ${fic.author}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: Colors.grey.shade700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Spacer(),
                      Row(
                        children: [
                          Icon(
                            Icons.library_books,
                            size: 16,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${NumberFormat.decimalPattern().format(fic.words)} words',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const Spacer(),
                          Icon(
                            _getReadStatusIcon(fic.readStatus),
                            size: 16,
                            color: _getReadStatusColor(fic.readStatus),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            fic.readStatus.toUpperCase(),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: _getReadStatusColor(fic.readStatus),
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
