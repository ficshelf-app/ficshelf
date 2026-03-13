import 'package:drift/drift.dart';
import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_harness.dart';
import 'support/route_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await resetTestPreferences();
    CustomShimmer.disableShimmer = true;
    Animate.defaultDuration = .zero;
  });

  tearDown(() {
    CustomShimmer.disableShimmer = false;
    Animate.defaultDuration = const Duration(milliseconds: 300);
  });

  group('DashboardScreen', () {
    testWidgets('shows quick update when currently reading exists', (tester) async {
      final deps = await registerWidgetRouteDeps();
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(id: 'reading-fic', title: 'Current Read', readStatus: .reading),
      );

      await pumpRoute(tester, buildDashboardRouter(), settleFor: const Duration(milliseconds: 700));

      expect(find.text('Quick Update'), findsOneWidget);
      expect(find.text('Current Read'), findsWidgets);
    });

    testWidgets('renders custom date label from route params', (tester) async {
      final deps = await registerWidgetRouteDeps();
      addTearDown(deps.dispose);

      await pumpRoute(
        tester,
        buildDashboardRouter(
          start: DateTime(2024, 1, 1),
          end: DateTime(2024, 1, 31),
          preset: 'custom',
        ),
        settleFor: const Duration(milliseconds: 600),
      );

      expect(find.textContaining('1/1/2024'), findsOneWidget);
      expect(find.textContaining('1/31/2024'), findsOneWidget);
    });

    testWidgets('shows milestone banner and dismisses it', (tester) async {
      final deps = await registerWidgetRouteDeps();
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(id: 'milestone-fic', title: 'First Fic'),
      );

      await pumpRoute(tester, buildDashboardRouter(), settleFor: const Duration(milliseconds: 800));

      expect(find.text('Milestone Unlocked!'), findsOneWidget);

      final dismissButton = tester.widget<IconButton>(find.byType(IconButton).first);
      dismissButton.onPressed!.call();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Milestone Unlocked!'), findsNothing);
    });

    testWidgets('switches discovery category from latest to recently finished', (tester) async {
      final deps = await registerWidgetRouteDeps();
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(id: 'latest-fic', title: 'Latest Fic', readStatus: .unread),
      );
      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'finished-fic',
          title: 'Finished Fic',
          readStatus: .finished,
          finishedAt: Value(DateTime.now()),
        ),
      );

      await pumpRoute(
        tester,
        buildDashboardRouter(parseFromRoute: true),
        settleFor: const Duration(milliseconds: 800),
      );

      expect(find.text('Latest Fic'), findsOneWidget);

      await tester.tap(find.text('Recently Finished'));
      await tester.pumpAndSettle();

      expect(find.text('Finished Fic'), findsOneWidget);
      expect(find.text('Latest Fic'), findsNothing);
    });
  });
}
