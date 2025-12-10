import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fic_tracker/components/display/custom_shimmer.dart';
import 'package:fic_tracker/components/fic/fic_cover_image.dart';
import 'package:fic_tracker/models/fic.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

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

    var isLoading =
        latestFinishedFicFuture.isLoading &&
        latestFinishedFicFuture.hasData == false;

    final latestFinishedFicDoc =
        latestFinishedFicFuture.data?.docs.isNotEmpty == true
        ? latestFinishedFicFuture.data!.docs.first
        : null;

    final latestFinishedFic = latestFinishedFicDoc != null
        ? Fic.fromJson(latestFinishedFicDoc.id, latestFinishedFicDoc.data())
        : null;

    return Card(
      elevation: 2,
      color: Theme.of(context).brightness == .dark ? context.surfaceVariant : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: isLoading
            ? null
            : () {
                GoRouterHelper(context).push('/fic/${latestFinishedFic!.id}');
              },
        child: SizedBox(
          height: 100,
          child: Row(
            crossAxisAlignment: .center,
            children: [
              Icon(Icons.check_circle, size: 40, color: context.primary),
              const SizedBox(width: 20),
              Column(
                crossAxisAlignment: .start,
                mainAxisAlignment: .start,
                mainAxisSize: .max,
                children: !isLoading
                    ? [
                        Text("Last Fic Finished", style: context.bodyMedium),
                        Text(
                          latestFinishedFic?.title ?? "",
                          maxLines: 1,
                          style: context.titleMedium!.copyWith(
                            fontWeight: .bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'by ${latestFinishedFic?.author ?? ""}',
                          style: context.bodyMedium,
                        ),
                        const Spacer(),
                        Text(
                          '${NumberFormat.decimalPattern().format(latestFinishedFic?.words ?? 0)} words',
                          style: context.bodySmall,
                        ),
                      ]
                    : [
                        Text("Last Fic Finished", style: context.bodyMedium),
                        const CustomShimmer(height: 24, width: 75),
                        const SizedBox(height: 4),
                        const CustomShimmer(height: 14, width: 100),
                        const Spacer(),
                        const CustomShimmer(height: 12, width: 90),
                      ],
              ).paddingOnly(right: 16).expanded(),
              if (!isLoading)
                FicCoverImage(
                  title: latestFinishedFic!.title,
                  author: latestFinishedFic.author,
                  height: 100,
                  width: 70,
                  titleFontSize: 8,
                  authorFontSize: 6,
                ),
            ],
          ),
        ).paddingAll(16.0),
      ),
    );
  }
}
