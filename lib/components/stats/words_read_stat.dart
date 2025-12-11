import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/components/display/error_card.dart';
import 'package:fic_tracker/components/display/loading_card.dart';
import 'package:fic_tracker/components/stats/stat_card.dart';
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

    final totalWordsFuture = useFuture(
      useMemoized(() {
        return applyDashboardFilters(
          client
              .from('fics')
              .select('word_count:words.sum()')
              .eq('read_status', 'finished'),
        ).single();
      }, [applyDashboardFilters, refreshTrigger]),
    );

    if (totalWordsFuture.isLoading && !totalWordsFuture.hasData) {
      return const LoadingCard(title: 'Words Read', icon: Icons.font_download);
    } else if (totalWordsFuture.hasData) {
      return StatCard(
        title: 'Words Read',
        value: totalWordsFuture.data!['word_count'],
        icon: Icons.font_download,
      );
    } else {
      return const ErrorCard(title: 'Words Read');
    }
  }
}
