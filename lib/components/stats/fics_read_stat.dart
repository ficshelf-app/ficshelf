import 'package:fic_shelf/components/stats/dashboard_stat_card.dart';
import 'package:fic_shelf/hooks/supabase_hooks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class FicsReadStat extends HookWidget {
  final Query Function(Query) applyDashboardFilters;
  final Query Function(Query)? applyPreviousPeriodFilters;
  final String? periodDescription;
  final int refreshTrigger;

  const FicsReadStat({
    super.key,
    required this.applyDashboardFilters,
    this.applyPreviousPeriodFilters,
    this.periodDescription,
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

    final previousTotalFicsFuture = useMemoized(() {
      if (applyPreviousPeriodFilters == null) return Future.value(null);
      return applyPreviousPeriodFilters!(
        client.from('fics').select('fic_count:id.count()').eq('read_status', 'finished'),
      ).single().then((data) => data['fic_count'] as int?);
    }, [applyPreviousPeriodFilters, refreshTrigger]);

    return DashboardStatCard(
      title: 'Fics Read',
      icon: Icons.menu_book,
      valueFuture: totalFicsFuture,
      previousValueFuture: previousTotalFicsFuture,
      periodDescription: periodDescription,
    );
  }
}
