import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fic_tracker/components/stat_card.dart';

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
      useMemoized(() {
        return ficsQuery
            .where("readStatus", isEqualTo: "finished")
            .aggregate(sum("words"))
            .get();
      }, [ficsQuery, refreshTrigger]),
    );

    String value;
    IconData icon;
    if (totalWordsFuture.hasError) {
      value = 'Error';
      icon = Icons.error_outline;
    } else if (totalWordsFuture.hasData) {
      value = (totalWordsFuture.data?.getSum("words") ?? 0).toString();
      icon = Icons.font_download;
    } else {
      value = '...';
      icon = Icons.font_download;
    }

    return StatCard(title: 'Words Read', value: value, icon: icon);
  }
}
