import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fic_tracker/components/fic_detail_card.dart';
import 'package:fic_tracker/models/fic.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class LastFicFinishedCard extends HookWidget {
  final int refreshTrigger;

  const LastFicFinishedCard({super.key, required this.refreshTrigger});

  @override
  Widget build(BuildContext context) {
    final latestFinishedFicFuture = useFuture(
      useMemoized(() {
        return FirebaseFirestore.instance
            .collection('fics')
            .where('addedBy', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
            .where('readStatus', isEqualTo: 'finished')
            .orderBy('finished', descending: true)
            .limit(1)
            .get();
      }, [refreshTrigger]),
    );

    if (latestFinishedFicFuture.connectionState == ConnectionState.waiting &&
        !latestFinishedFicFuture.hasData) {
      return const SizedBox(
        height: 150,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final latestFinishedFicDoc =
        latestFinishedFicFuture.data?.docs.isNotEmpty == true
        ? latestFinishedFicFuture.data!.docs.first
        : null;

    final latestFinishedFic = latestFinishedFicDoc != null
        ? Fic.fromJson(latestFinishedFicDoc.id, latestFinishedFicDoc.data())
        : null;

    return latestFinishedFic == null
        ? nil
        : FicDetailCard(
            title: 'Last Fic Finished',
            fic: latestFinishedFic,
            icon: Icons.check_circle,
          );
  }
}
