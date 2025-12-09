import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fic_tracker/components/stat_card.dart';

class FicsReadStat extends HookWidget {
  final Query ficsQuery;
  final int refreshTrigger;

  const FicsReadStat({
    super.key,
    required this.ficsQuery,
    required this.refreshTrigger,
  });

  @override
  Widget build(BuildContext context) {
    final totalFicsFuture = useFuture(
      useMemoized(() {
        return ficsQuery.count().get();
      }, [ficsQuery, refreshTrigger]),
    );

    String value;
    IconData icon;

    if (totalFicsFuture.hasError) {
      value = 'Error';
      icon = Icons.error_outline;
    } else if (totalFicsFuture.hasData) {
      value = (totalFicsFuture.data?.count ?? 0).toString();
      icon = Icons.menu_book;
    } else {
      value = '...';
      icon = Icons.menu_book;
    }

    return StatCard(title: 'Fics Read', value: value, icon: icon);
  }
}
