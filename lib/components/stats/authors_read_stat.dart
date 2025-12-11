import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/components/display/error_card.dart';
import 'package:fic_tracker/components/display/loading_card.dart';
import 'package:fic_tracker/components/stats/stat_card.dart';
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

    final distinctAuthorsFuture = useFuture(
      useMemoized(
        () => applyDashboardFilters(
          client.from('fics').select('author, count()').eq('user', user!.id),
        ),
        [applyDashboardFilters, refreshTrigger],
      ),
    );

    if (distinctAuthorsFuture.isLoading && !distinctAuthorsFuture.hasData) {
      return const LoadingCard(title: 'Authors Read', icon: Icons.people);
    } else if (distinctAuthorsFuture.hasData) {
      return StatCard(
        title: 'Authors Read',
        value: distinctAuthorsFuture.data!.length,
        icon: Icons.people,
      );
    } else {
      return const ErrorCard(title: 'Authors Read');
    }
  }
}
