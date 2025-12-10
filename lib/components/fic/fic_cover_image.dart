import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';

class FicCoverImage extends StatelessWidget {
  final String title;
  final String author;
  final double width;
  final double height;
  final double titleFontSize;
  final double authorFontSize;

  const FicCoverImage({
    super.key,
    required this.title,
    required this.author,
    this.width = 80,
    this.height = 120,
    this.titleFontSize = 10,
    this.authorFontSize = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: Theme.of(context).brightness == Brightness.light
                ? [context.primary.darken(10), context.primary.darken(40)]
                : [context.primary.darken(50), context.primary.darken(70)],
          ),
          borderRadius: BorderRadius.circular(5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: titleFontSize,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            if (author.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'by $author',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withAlpha((0.8 * 255).round()),
                  fontSize: authorFontSize,
                  fontStyle: FontStyle.italic,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ).paddingAll(8.0),
      ),
    );
  }
}
