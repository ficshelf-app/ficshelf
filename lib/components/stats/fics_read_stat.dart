import 'package:fic_tracker/components/stats/dashboard_stat_card.dart';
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

    final totalFicsFuture = useMemoized(
      () => applyDashboardFilters(
        client.from('fics').select('fic_count:id.count()').eq('read_status', 'finished'),
      ).single().then((data) => data['fic_count'] as int?),
      [applyDashboardFilters, refreshTrigger],
    );

    return DashboardStatCard(
      title: 'Fics Read',
      icon: Icons.menu_book,
      valueFuture: totalFicsFuture,
    );
  }
}
