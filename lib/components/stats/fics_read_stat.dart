import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/components/display/error_card.dart';
import 'package:fic_tracker/components/display/loading_card.dart';
import 'package:fic_tracker/components/stats/stat_card.dart';
import 'package:fic_tracker/hooks/supabase_hooks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class FicsReadStat extends HookWidget {
  final Query Function(Query) applyDashboardFilters;
  final int refreshTrigger;

  const FicsReadStat({
    super.key,
    required this.applyDashboardFilters,
    required this.refreshTrigger,
  });

  @override
  Widget build(BuildContext context) {
    final client = useClient();

    final totalFicsFuture = useFuture(
      useMemoized(
        () => applyDashboardFilters(
          client.from('fics').select('fic_count:id.count()'),
        ).single(),
        [applyDashboardFilters, refreshTrigger],
      ),
    );

    if (totalFicsFuture.isLoading && !totalFicsFuture.hasData) {
      return const LoadingCard(title: 'Fics Read', icon: Icons.menu_book);
    } else if (totalFicsFuture.hasData) {
      return StatCard(
        title: 'Fics Read',
        value: totalFicsFuture.data!['fic_count'],
        icon: Icons.menu_book,
      );
    } else {
      return const ErrorCard(title: 'Fics Read');
    }
  }
}
