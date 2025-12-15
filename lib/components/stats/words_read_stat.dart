import 'package:fic_shelf/components/stats/dashboard_stat_card.dart';
import 'package:fic_shelf/hooks/supabase_hooks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class WordsReadStat extends HookWidget {
  final Query Function(Query) applyDashboardFilters;
  final Query Function(Query)? applyPreviousPeriodFilters;
  final String? periodDescription;
  final int refreshTrigger;

  const WordsReadStat({
    super.key,
    required this.applyDashboardFilters,
    this.applyPreviousPeriodFilters,
    this.periodDescription,
    required this.refreshTrigger,
  });

  @override
  Widget build(BuildContext context) {
    final client = useClient();

    final totalWordsFuture = useMemoized(() {
      return applyDashboardFilters(
        client.from('fics').select('word_count:words.sum()').eq('read_status', 'finished'),
      ).single().then((data) => data['word_count'] as int?);
    }, [applyDashboardFilters, refreshTrigger]);

    final previousTotalWordsFuture = useMemoized(() {
      if (applyPreviousPeriodFilters == null) return Future.value(null);
      return applyPreviousPeriodFilters!(
        client.from('fics').select('word_count:words.sum()').eq('read_status', 'finished'),
      ).single().then((data) => data['word_count'] as int?);
    }, [applyPreviousPeriodFilters, refreshTrigger]);

    return DashboardStatCard(
      title: 'Words Read',
      icon: Icons.font_download,
      valueFuture: totalWordsFuture,
      previousValueFuture: previousTotalWordsFuture,
      periodDescription: periodDescription,
    );
  }
}
