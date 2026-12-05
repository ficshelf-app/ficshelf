import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/features/wrapped/widgets/wrapped_player.dart';
import 'package:ficshelf/features/wrapped/wrapped_deck.dart';
import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:ficshelf/features/wrapped/wrapped_stats_query.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class WrappedStoryScreen extends HookWidget {
  const new({@PathParam() required this.year, super.key});

  final int year;

  @override
  Widget build(BuildContext context) {
    final attempt = useState(0);
    final play = useState((year: year, run: 0));
    final snapshot = useFuture(
      useMemoized(() {
        final db = getIt<Database>();
        return (db.loadWrappedStats(play.value.year), db.wrappedYears()).wait;
      }, [play.value, attempt.value]),
      preserveState: false,
    );
    final slides = useMemoized(
      () => switch (snapshot.data) {
        (final stats, final years) => buildWrappedDeck(
          stats,
          years: years,
          onPlayYear: (year) => play.value = (year: year, run: play.value.run + 1),
        ),
        null => null,
      },
      [snapshot.data],
    );

    return Scaffold(
      backgroundColor: snapshot.hasError ? null : WrappedPalette.navyFoil.background,
      body: switch ((slides, snapshot.error)) {
        (final slides?, _) => WrappedPlayer(
          key: ValueKey(play.value),
          slides: slides,
          onClose: () => context.router.maybePop(),
        ),
        (_, final error?) => AppStateView.error(
          title: "Couldn't load your Wrapped",
          message: userMessage(error),
          onRetry: () => attempt.value++,
        ),
        _ => const Center(child: M3ELoadingIndicator()),
      },
    );
  }
}
