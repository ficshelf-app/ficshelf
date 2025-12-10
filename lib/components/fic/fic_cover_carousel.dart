import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/components/display/custom_shimmer.dart';
import 'package:fic_tracker/components/fic/fic_cover_image.dart';
import 'package:fic_tracker/models/fic.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';

class FicCoverCarousel extends HookWidget {
  final List<Fic> fics;

  const FicCoverCarousel({super.key, required this.fics});

  @override
  Widget build(BuildContext context) {
    return ListView(
      scrollDirection: Axis.horizontal,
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
        if (fics.isEmpty)
          const CustomShimmer(height: 200, width: 130).paddingLTRB(5, 4, 5, 8),
        const SizedBox(width: 3),
      ],
    );
  }
}
