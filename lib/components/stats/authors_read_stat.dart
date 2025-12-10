import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fic_tracker/components/display/error_card.dart';
import 'package:fic_tracker/components/display/loading_card.dart';
import 'package:fic_tracker/components/stats/stat_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class AuthorsReadStat extends HookWidget {
  final Query ficsQuery;
  final int refreshTrigger;

  const AuthorsReadStat({
    super.key,
    required this.ficsQuery,
    required this.refreshTrigger,
  });

  @override
  Widget build(BuildContext context) {
    final ficsSnapshot = useFuture(
      useMemoized(() => ficsQuery.get(), [ficsQuery, refreshTrigger]),
    );

    if (ficsSnapshot.hasData) {
      final docs = ficsSnapshot.data!.docs;
      final authors = docs
          .map((doc) => doc['author'] as String?)
          .where((author) => author != null)
          .toSet();
      return StatCard(
        title: 'Authors Read',
        value: authors.length,
        icon: Icons.people,
      );
    } else if (ficsSnapshot.isLoading) {
      return const LoadingCard(title: 'Authors Read', icon: Icons.people);
    } else {
      return const ErrorCard(title: 'Authors Read');
    }
  }
}
