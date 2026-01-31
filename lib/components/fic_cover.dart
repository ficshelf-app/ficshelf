import 'package:awesome_extensions/awesome_extensions_flutter.dart';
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
    this.authorFontSize = 10,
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
          boxShadow: [
            BoxShadow(color: Colors.black.withAlpha(50), blurRadius: 4, offset: const Offset(2, 2)),
          ],
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            stops: const [0.0, 0.04, 0.08, 0.5, 1.0],
            colors: Theme.of(context).brightness == .light
                ? [
                    context.primary.darken(20),
                    context.primary.lighten(10),
                    context.primary.darken(5),
                    context.primary,
                    context.primary.darken(5),
                  ]
                : [
                    context.primary.darken(60),
                    context.primary.darken(40),
                    context.primary.darken(55),
                    context.primary.darken(50),
                    context.primary.darken(55),
                  ],
          ),
          borderRadius: const .only(
            topRight: .circular(5),
            bottomRight: .circular(5),
            topLeft: .circular(2),
            bottomLeft: .circular(2),
          ),
        ),
        child: Column(
          mainAxisAlignment: .center,
          children: [
            Text(
              title,
              textAlign: .center,
              style: TextStyle(color: Colors.white, fontSize: titleFontSize, fontWeight: .bold),
              maxLines: 3,
              overflow: .ellipsis,
            ),
            if (author.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'by $author',
                textAlign: .center,
                style: TextStyle(
                  color: Colors.white.withAlpha((0.9 * 255).round()),
                  fontSize: authorFontSize,
                  fontWeight: .normal,
                ),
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
