import 'package:fic_tracker/models/fic_doc.dart';
import 'package:flutter/material.dart';

class FicDetailCard extends StatelessWidget {
  final String title;
  final FicDoc? doc;
  final IconData icon;

  const FicDetailCard({
    super.key,
    required this.title,
    required this.doc,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 24.0, color: Theme.of(context).primaryColor),
                const SizedBox(width: 8.0),
                Text(title, style: Theme.of(context).textTheme.headlineSmall),
              ],
            ),
            const Divider(),
            doc == null
                ? Text(
                    'No fic found.',
                    style: Theme.of(context).textTheme.bodyLarge,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doc!.title,
                        style: Theme.of(context).textTheme.titleLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        'by ${doc!.author}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        '${doc!.words} words',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
          ],
        ),
      ),
    );
  }
}
