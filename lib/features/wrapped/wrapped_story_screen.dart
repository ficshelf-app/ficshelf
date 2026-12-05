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
    final snapshot = useFuture(
      useMemoized(() => getIt<Database>().loadWrappedStats(year), [year, attempt.value]),
    );
    final slides = useMemoized(
      () => snapshot.data == null ? null : buildWrappedDeck(snapshot.data!),
      [snapshot.data],
    );

    return Scaffold(
      backgroundColor: snapshot.hasError ? null : WrappedPalette.navyFoil.background,
      body: switch ((slides, snapshot.error)) {
        (final slides?, _) => WrappedPlayer(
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
