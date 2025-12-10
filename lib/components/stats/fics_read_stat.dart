import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fic_tracker/components/error_card.dart';
import 'package:fic_tracker/components/loading_card.dart';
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

    if (totalFicsFuture.hasData) {
      return StatCard(
        title: 'Fics Read',
        value: totalFicsFuture.data!.count!,
        icon: Icons.menu_book,
      );
    } else if (totalFicsFuture.isLoading) {
      return const LoadingCard(title: 'Fics Read', icon: Icons.menu_book);
    } else {
      return const ErrorCard(title: 'Fics Read');
    }
  }
}
