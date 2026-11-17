import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/sealed_header.dart';
import 'package:ficshelf/features/dashboard/widgets/stats/stat_card.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() {
    CustomShimmer.disableShimmer = true;
    Animate.defaultDuration = .zero;
  });

  tearDown(() {
    CustomShimmer.disableShimmer = false;
    Animate.defaultDuration = const Duration(milliseconds: 300);
  });

  testWidgets('lead card keeps its tone and seal across loading, error and data', (tester) async {
    final snapshots = [
      const AsyncSnapshot<int?>.waiting(),
      AsyncSnapshot<int?>.withError(ConnectionState.done, Exception('boom')),
      const AsyncSnapshot<int?>.withData(ConnectionState.active, 42),
    ];
    final themes = Themes.m3e;

    for (final snapshot in snapshots) {
      await tester.pumpWidget(
        M3ETheme(
          data: themes,
          child: MaterialApp(
            home: StatCard(
              title: 'Words Read',
              icon: M3EIcons.font_download,
              snapshot: snapshot,
              tone: .primary,
              lead: true,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      final card = tester.widget<M3ECard>(find.byType(M3ECard));
      expect(card.color, themes.colorScheme.primaryContainer);
      expect(find.byType(SealBadge), findsOneWidget);
    }
  });
}
