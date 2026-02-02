import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';

class FicCover extends StatelessWidget {
  final String title;
  final String author;
  final double width;
  final double height;
  final double titleFontSize;
  final double authorFontSize;

  const FicCover({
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
      margin: .zero,
      shape: RoundedRectangleBorder(borderRadius: .circular(8)),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: .topLeft,
            end: .bottomRight,
            colors: Theme.of(context).brightness == .light
                ? [context.primary.darken(10), context.primary.darken(40)]
                : [context.primary.darken(50), context.primary.darken(70)],
          ),
          borderRadius: .circular(5),
        ),
        child: Column(
          mainAxisAlignment: .center,
          children: [
            AutoSizeText(
              title,
              textAlign: .center,
              maxFontSize: titleFontSize,
              minFontSize: titleFontSize / 2,
              wrapWords: false,
              style: const TextStyle(color: Colors.white, fontWeight: .bold),
              maxLines: 3,
              overflow: .ellipsis,
            ),
            if (author.isNotEmpty) ...[
              const SizedBox(height: 4),
              AutoSizeText(
                'by $author',
                textAlign: .center,
                maxFontSize: authorFontSize,
                minFontSize: authorFontSize / 2,
                wrapWords: false,
                style: TextStyle(color: Colors.white.withAlpha((0.8 * 255).round())),
                maxLines: 2,
                overflow: .ellipsis,
              ),
            ],
          ],
        ).paddingAll(8.0),
      ),
    );
  }
}
