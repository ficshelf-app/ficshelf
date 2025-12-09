import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/components/fic_cover_image.dart';
import 'package:fic_tracker/models/fic_doc.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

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
      elevation: 2,
      child: InkWell(
        onTap: () {
          GoRouterHelper(context).push('/fic/${doc!.id}');
        },
        child: Row(
          crossAxisAlignment: .center,
          children: [
            Icon(icon, size: 40, color: context.primary),
            const SizedBox(width: 20),
            Column(
              crossAxisAlignment: .start,
              mainAxisAlignment: .center,
              children: [
                Text(title, style: context.bodyMedium),
                Text(
                  doc!.title,
                  style: context.titleLarge!.copyWith(fontWeight: .bold),
                  overflow: TextOverflow.ellipsis,
                ),
                Text('by ${doc!.author}', style: context.titleMedium),
                const SizedBox(height: 8.0),
                Text(
                  '${NumberFormat.decimalPattern().format(doc!.words)} words',
                  style: context.bodyMedium,
                ),
              ],
            ),
            const Spacer(),
            FicCoverImage(
              title: doc!.title,
              author: doc!.author,
              height: 100,
              width: 70,
              titleFontSize: 8,
              authorFontSize: 6,
            ),
          ],
        ),
      ).paddingSymmetric(horizontal: 16.0, vertical: 24.0),
    );
  }
}
