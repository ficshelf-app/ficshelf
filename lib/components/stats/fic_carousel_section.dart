import 'package:awesome_extensions/awesome_extensions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fic_tracker/components/display/custom_shimmer.dart';
import 'package:fic_tracker/components/fic/fic_cover_carousel.dart';
import 'package:fic_tracker/models/fic.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class FicCarouselSection extends HookWidget {
  final int refreshTrigger;

  const FicCarouselSection({super.key, required this.refreshTrigger});

  @override
  Widget build(BuildContext context) {
    final inProgressFicsFuture = useFuture(
      useMemoized(() {
        return FirebaseFirestore.instance
            .collection('fics')
            .where('addedBy', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
            .where('readStatus', isEqualTo: 'in-progress')
            .orderBy('added', descending: true)
            .limit(5)
            .get();
      }, [refreshTrigger]),
    );

    final unreadFicsFuture = useFuture(
      useMemoized(() {
        return FirebaseFirestore.instance
            .collection('fics')
            .where('addedBy', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
            .where('readStatus', isEqualTo: 'unread')
            .orderBy('added', descending: true)
            .limit(5)
            .get();
      }, [refreshTrigger]),
    );

    final latestFicsFuture = useFuture(
      useMemoized(() {
        return FirebaseFirestore.instance
            .collection('fics')
            .where('addedBy', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
            .orderBy('added', descending: true)
            .limit(5)
            .get();
      }, [refreshTrigger]),
    );

    final bool isLoading =
        (inProgressFicsFuture.isLoading &&
            inProgressFicsFuture.hasData == false) ||
        (unreadFicsFuture.isLoading && unreadFicsFuture.hasData == false) ||
        (latestFicsFuture.isLoading && latestFicsFuture.hasData == false);

    final inProgressFics =
        inProgressFicsFuture.data?.docs
            .map((doc) => Fic.fromJson(doc.id, doc.data()))
            .toList() ??
        [];
    final unreadFics =
        unreadFicsFuture.data?.docs
            .map((doc) => Fic.fromJson(doc.id, doc.data()))
            .toList() ??
        [];
    final latestFics =
        latestFicsFuture.data?.docs
            .map((doc) => Fic.fromJson(doc.id, doc.data()))
            .toList() ??
        [];

    if (inProgressFicsFuture.hasError)
      debugPrint("inProgressFicsFuture error: ${inProgressFicsFuture.error}");
    if (unreadFicsFuture.hasError)
      debugPrint("unreadFicsFuture error: ${unreadFicsFuture.error}");
    if (latestFicsFuture.hasError)
      debugPrint("latestFicsFuture error: ${latestFicsFuture.error}");

    List<Fic> carouselFics;
    String carouselTitle;

    if (inProgressFics.isNotEmpty) {
      carouselFics = inProgressFics;
      carouselTitle = 'In-Progress Fics';
    } else if (unreadFics.isNotEmpty) {
      carouselFics = unreadFics;
      carouselTitle = 'Unread Fics';
    } else {
      carouselFics = latestFics;
      carouselTitle = 'Recently Added Fics';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: .min,
      children: [
        (!isLoading
                ? Text(carouselTitle)
                : const CustomShimmer(width: 128, height: 20))
            .paddingStart(9),
        SizedBox(height: 208, child: FicCoverCarousel(fics: carouselFics)),
      ],
    );
  }
}
