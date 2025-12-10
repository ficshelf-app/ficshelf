import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fic_tracker/components/display/error_card.dart';
import 'package:fic_tracker/components/display/loading_card.dart';
import 'package:fic_tracker/components/stats/stat_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class WordsReadStat extends HookWidget {
  final Query ficsQuery;
  final int refreshTrigger;

  const WordsReadStat({
    super.key,
    required this.ficsQuery,
    required this.refreshTrigger,
  });

  @override
  Widget build(BuildContext context) {
    final totalWordsFuture = useFuture(
      useMemoized(() async {
        return ficsQuery
            .where("readStatus", isEqualTo: "finished")
            .aggregate(sum("words"))
            .get();
      }, [ficsQuery, refreshTrigger]),
    );

    if (totalWordsFuture.hasData) {
      return StatCard(
        title: 'Words Read',
        value: totalWordsFuture.data!.getSum("words")!.toInt(),
        icon: Icons.font_download,
      );
    } else if (totalWordsFuture.isLoading) {
      return const LoadingCard(title: 'Words Read', icon: Icons.font_download);
    } else {
      return const ErrorCard(title: 'Words Read');
    }
  }
}
