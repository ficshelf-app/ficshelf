import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/features/details/widgets/details_quick_stats.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_harness.dart';

void main() {
  testWidgets('tapping DetailsQuickStats cycles inline word equivalents', (tester) async {
    final fic = createTestFic(words: 481000, chapters: 24);

    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(body: DetailsQuickStats(isLoading: false, fic: fic)),
        ),
      ),
    );

    expect(find.textContaining('481K words'), findsOneWidget);

    await tester.tap(find.byType(DetailsQuickStats));
    await tester.pump();
    expect(find.textContaining('32h 4m read'), findsOneWidget);

    await tester.tap(find.byType(DetailsQuickStats));
    await tester.pump();
    expect(find.textContaining('6 novels'), findsOneWidget);

    await tester.tap(find.byType(DetailsQuickStats));
    await tester.pump();
    expect(find.textContaining('1× LotR'), findsOneWidget);

    await tester.tap(find.byType(DetailsQuickStats));
    await tester.pump();
    expect(find.textContaining('0.4× Harry Potter'), findsOneWidget);

    await tester.tap(find.byType(DetailsQuickStats));
    await tester.pump();
    expect(find.textContaining('481K words'), findsOneWidget);
  });
}
