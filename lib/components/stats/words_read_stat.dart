import 'package:fic_tracker/components/stats/dashboard_stat_card.dart';
import 'package:fic_tracker/hooks/supabase_hooks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class WordsReadStat extends HookWidget {
  final Query Function(Query) applyDashboardFilters;
  final int refreshTrigger;

  const WordsReadStat({
    super.key,
    required this.applyDashboardFilters,
    required this.refreshTrigger,
  });

  @override
  Widget build(BuildContext context) {
    final client = useClient();

    final totalWordsFuture = useMemoized(
      () => applyDashboardFilters(
        client.from('fics').select('word_count:words.sum()').eq('read_status', 'finished'),
      ).single().then((data) => data['word_count'] as int?),
      [applyDashboardFilters, refreshTrigger],
    );

    return DashboardStatCard(
      title: 'Words Read',
      icon: Icons.font_download,
      valueFuture: totalWordsFuture,
    );
  }
}
