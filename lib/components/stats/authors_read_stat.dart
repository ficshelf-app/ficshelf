import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fic_tracker/components/stat_card.dart';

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

    String value;
    IconData icon;

    if (ficsSnapshot.hasError) {
      value = 'Error';
      icon = Icons.error_outline;
    } else if (ficsSnapshot.hasData) {
      final docs = ficsSnapshot.data!.docs;
      final authors = docs
          .map((doc) => doc['author'] as String?)
          .where((author) => author != null)
          .toSet();
      value = authors.length.toString();
      icon = Icons.people;
    } else {
      value = '...';
      icon = Icons.people;
    }

    return StatCard(title: 'Authors Read', value: value, icon: icon);
  }
}
