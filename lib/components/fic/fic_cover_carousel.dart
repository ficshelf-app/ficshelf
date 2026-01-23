import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/fic/fic_cover_image.dart';
import 'package:ficshelf/components/fic/fic_cover_shimmer.dart';
import 'package:ficshelf/database/database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';

class FicCoverCarousel extends HookWidget {
  final List<Fic> fics;
  final Widget? seeAll;

  const FicCoverCarousel({super.key, required this.fics, this.seeAll});

  @override
  Widget build(BuildContext context) {
    return ListView(
      scrollDirection: .horizontal,
      children: [
        const SizedBox(width: 3),
        for (var fic in fics)
          InkWell(
            onTap: () {
              GoRouterHelper(context).push('/fic/${fic.id}', extra: fic);
            },
            child: FicCoverImage(
              title: fic.title,
              author: fic.author,
              width: 130,
              height: 200,
              titleFontSize: 14,
              authorFontSize: 12,
            ).paddingLTRB(5, 4, 5, 8),
          ),
        if (seeAll != null) seeAll!.paddingLTRB(5, 4, 5, 8),
        if (fics.isEmpty)
          for (var i = 0; i < 3; i++)
            const FicCoverShimmer(height: 200, width: 130).paddingLTRB(5, 4, 5, 8),
        const SizedBox(width: 3),
      ],
    );
  }
}
