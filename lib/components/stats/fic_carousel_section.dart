import 'package:awesome_extensions/awesome_extensions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fic_tracker/components/fic_cover_carousel.dart';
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
        inProgressFicsFuture.connectionState == ConnectionState.waiting ||
        unreadFicsFuture.connectionState == ConnectionState.waiting ||
        latestFicsFuture.connectionState == ConnectionState.waiting;

    if (isLoading && !inProgressFicsFuture.hasData) {
      return const Center(child: CircularProgressIndicator());
    }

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
      carouselTitle = 'Latest Added Fics';
    }

    if (carouselFics.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(carouselTitle).paddingOnly(top: 8, left: 8),
        FicCoverCarousel(fics: carouselFics),
      ],
    );
  }
}
