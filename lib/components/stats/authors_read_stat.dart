import 'package:fic_shelf/components/stats/dashboard_stat_card.dart';
import 'package:fic_shelf/hooks/supabase_hooks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class AuthorsReadStat extends HookWidget {
  final Query Function(Query) applyDashboardFilters;
  final Query Function(Query)? applyPreviousPeriodFilters;
  final String? periodDescription;
  final int refreshTrigger;

  const AuthorsReadStat({
    super.key,
    required this.applyDashboardFilters,
    this.applyPreviousPeriodFilters,
    this.periodDescription,
    required this.refreshTrigger,
  });

  @override
  Widget build(BuildContext context) {
    var client = useClient();
    var user = useCurrentUser();

    final distinctAuthorsFuture = useMemoized(
      () => applyDashboardFilters(
        client
            .from('fics')
            .select('author, count()')
            .eq('user', user!.id)
            .eq('read_status', 'finished'),
      ).then((data) => data.length),
      [applyDashboardFilters, refreshTrigger],
    );

    final previousDistinctAuthorsFuture = useMemoized(() {
      if (applyPreviousPeriodFilters == null) return Future.value(null);
      return applyPreviousPeriodFilters!(
        client
            .from('fics')
            .select('author, count()')
            .eq('user', user!.id)
            .eq('read_status', 'finished'),
      ).then((data) => data.length);
    }, [applyPreviousPeriodFilters, refreshTrigger]);

    return DashboardStatCard(
      title: 'Authors Read',
      icon: Icons.people,
      valueFuture: distinctAuthorsFuture,
      previousValueFuture: previousDistinctAuthorsFuture,
      periodDescription: periodDescription,
    );
  }
}
