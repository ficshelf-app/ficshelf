import 'package:fic_tracker/components/stats/dashboard_stat_card.dart';
import 'package:fic_tracker/hooks/supabase_hooks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class AuthorsReadStat extends HookWidget {
  final Query Function(Query) applyDashboardFilters;
  final int refreshTrigger;

  const AuthorsReadStat({
    super.key,
    required this.applyDashboardFilters,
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

    return DashboardStatCard(
      title: 'Authors Read',
      icon: Icons.people,
      valueFuture: distinctAuthorsFuture,
    );
  }
}
