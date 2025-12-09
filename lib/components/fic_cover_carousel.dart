import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/components/fic_cover_image.dart';
import 'package:fic_tracker/models/fic_doc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';

class FicCoverCarousel extends HookWidget {
  final List<FicDoc> fics;

  const FicCoverCarousel({super.key, required this.fics});

  @override
  Widget build(BuildContext context) {
    if (fics.isEmpty) {
      return const SizedBox.shrink(); // Don't show carousel if no fics
    }

    return SizedBox.fromSize(
      size: const Size.fromHeight(200),
      child: CarouselView(
        scrollDirection: .horizontal,
        itemExtent: 133,
        shrinkExtent: 133,
        itemClipBehavior: .none,
        onTap: (int item) {
          GoRouterHelper(context).push('/fic/${fics[item].id}');
        },
        children: [
          for (var fic in fics)
            FicCoverImage(
              title: fic.title,
              author: fic.author,
              width: 133,
              height: 200,
              titleFontSize: 14,
              authorFontSize: 12,
            ).paddingAll(4),
        ],
      ),
    );
  }
}
